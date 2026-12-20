# Keep sub-cent costs distinguishable from zero in both reports.
aws-format-costs() {
    awk -F '\t' '
        NF == 1 {print; next}
        NF == 2 && NR == 1 {printf "%-48s %12s\n", $1, $2; next}
        {
            amount = sprintf("%.2f", $2)
            if ($2 != 0 && $2 > -0.01 && $2 < 0.01)
                amount = sprintf("%.6g", $2)
            printf "%-48s %12s%s\n", $1, amount, (NF == 3 ? " " $3 : "")
        }'
}

# AWS Cost Explorer, using the active AWS CLI profile.
aws-usage() {
    emulate -L zsh
    setopt pipefail
    zmodload zsh/datetime || return
    local -x TZ=UTC
    local now=$EPOCHSECONDS current month end next today
    strftime -s current '%Y-%m' "$now"
    month=${1-$current}
    if [[ $month == --forecast && $# == 1 ]]; then
        month=$current
    fi
    if (( $# > 1 )) || [[ $month != [0-9][0-9][0-9][0-9]-(0[1-9]|1[0-2]) || $month > $current ]]; then
        print -u2 'Usage: aws-usage [YYYY-MM | --forecast]'
        return 2
    fi

    # Cost Explorer excludes the end date.
    if [[ $month == *-12 ]]; then
        next="$((${month%-*} + 1))-01-01"
    else
        printf -v next '%s-%02d-01' "${month%-*}" "$((10#${month#*-} + 1))"
    fi

    if [[ $1 == --forecast ]]; then
        strftime -s today '%Y-%m-%d' "$now"
        local forecast actual=0
        forecast=$(aws ce get-cost-forecast --region us-east-1 --no-cli-pager --output json \
            --time-period "Start=$today,End=$next" --granularity DAILY \
            --metric UNBLENDED_COST) || return
        # Today's partial charges overlap the forecast. Skip an empty range on day one.
        if [[ $today != $month-01 ]]; then
            actual=$(aws ce get-cost-and-usage --region us-east-1 --no-cli-pager --output json \
                --time-period "Start=$month-01,End=$today" --granularity MONTHLY \
                --metrics UnblendedCost |
                jq -er '[.ResultsByTime[].Total.UnblendedCost.Amount | tonumber] | add') || return
        fi
        jq -er --argjson actual "$actual" --arg month "$month" '
            (.Total.Amount | tonumber) as $remaining |
            ["Reported through yesterday", $actual, .Total.Unit],
            ["Forecast from today", $remaining, .Total.Unit],
            ["Projected total for " + $month, ($actual + $remaining), .Total.Unit]
            | @tsv' <<< "$forecast" |
            aws-format-costs
        return
    fi

    end=$next
    if [[ $month == $current ]]; then
        strftime -s end '%Y-%m-%d' $((now + 86400))
    fi

    aws ce get-cost-and-usage --region us-east-1 --no-cli-pager --output json \
        --time-period "Start=$month-01,End=$end" --granularity MONTHLY \
        --metrics UnblendedCost --group-by Type=DIMENSION,Key=SERVICE |
        jq -r --arg month "$month" '
            .ResultsByTime as $periods |
            [$periods[].Groups[] | {service: .Keys[0],
              cost: (.Metrics.UnblendedCost.Amount | tonumber),
              unit: .Metrics.UnblendedCost.Unit}] as $rows |
            if ($rows | length) == 0 then "No cost data for \($month)"
            else
                (["AWS service (" + $month + ")", $rows[0].unit] | @tsv),
                ($rows | sort_by(-.cost)[] | select(.cost != 0) | [.service, .cost] | @tsv),
                ([if any($periods[]; .Estimated) then "Total (estimated)" else "Total" end,
                  ($rows | map(.cost) | add)] | @tsv)
            end' |
        aws-format-costs
}
