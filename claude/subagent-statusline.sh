#!/usr/bin/env bash
# Claude Code subagent status line: one row per subagent in the agent panel,
#   name · model · effort │ ctx ███░░░░░░░ 23% 46k │ label
# Reads {columns, tasks[]} on stdin, writes {"id","content"} per row
# (see https://code.claude.com/docs/en/statusline#subagent-status-lines).

jq -c '
  def esc($c): "\u001b[" + $c + "m";
  def rst: esc("0");
  def dim: esc("2");
  def c256($n): esc("38;5;" + ($n | tostring));

  # Display width: CJK and other wide glyphs take two cells.
  def width: explode | map(if . >= 4352 then 2 else 1 end) | add // 0;
  def clip($w):
    if width <= $w then .
    else reduce explode[] as $c ({s: "", w: 0};
        ($c | if . >= 4352 then 2 else 1 end) as $cw
        | if .w + $cw > $w - 1 then . else .s += ([$c] | implode) | .w += $cw end)
      | .s + "…" end;

  # claude-opus-5-5 -> Opus 5.5, claude-haiku-4-5-20251001 -> Haiku 4.5
  def model_name:
    if . == null then "…"
    else sub("^(us\\.|eu\\.)?anthropic\\."; "") | sub("^claude-"; "") | sub("-[0-9]{8}.*$"; "")
      | sub("\\[1m\\]$"; "")
      | capture("^(?<f>[a-z]+)-(?<v>[0-9]+(-[0-9]+)?)$")
        as $m | ($m.f[0:1] | ascii_upcase) + $m.f[1:] + " " + ($m.v | gsub("-"; "."))
      // .
    end;

  def effort_color:
    {low: dim, medium: esc("36"), high: esc("34"), xhigh: esc("35"), max: esc("1;35")}[.] // "";

  def ctx_color: if . >= 80 then c256(131) elif . >= 50 then c256(137) else c256(65) end;

  def tok: if . >= 1000000 then "\(. / 100000 | floor / 10)M"
    elif . >= 1000 then "\(. / 1000 | round)k" else tostring end;

  def bar($p): ($p * 10 / 100 | round | if . > 10 then 10 else . end) as $f
    | ($p | ctx_color) + ("█" * $f) + c256(238) + ("░" * (10 - $f)) + rst;

  (.columns // 120) as $cols
  | .tasks[]
  | (.name // .agentType // "agent") as $name
  | (.model | model_name) as $model
  | (.effort | if . == null then "" else tostring end) as $effort
  | (if .contextWindowSize then (.tokenCount * 100 / .contextWindowSize) else null end) as $pct
  | (if .status == "completed" then "✓ " elif .status == "failed" or .status == "killed" then "✗ " else "" end) as $mark
  | ($mark + $name + " · " + $model + (if $effort != "" then " · " + $effort else "" end)) as $head_plain
  | (if $pct != null then "ctx ░░░░░░░░░░ \($pct | round)% \(.tokenCount | tok)" else "\(.tokenCount | tok) tok" end) as $ctx_plain
  | ($cols - ($head_plain | width) - ($ctx_plain | width) - 6) as $room
  | {
      id,
      content: (
        $mark + esc("1") + $name + rst
        + dim + " · " + rst + $model
        + (if $effort != "" then dim + " · " + rst + ($effort | effort_color) + $effort + rst else "" end)
        + dim + " │ " + rst
        + (if $pct != null then "ctx " + bar($pct) + " " + ($pct | ctx_color) + "\($pct | round)%" + rst
             + dim + " \(.tokenCount | tok)" + rst
           else dim + $ctx_plain + rst end)
        + (if $room > 8 then dim + " │ " + (.label // .description // "" | gsub("\\s+"; " ") | clip($room)) + rst else "" end)
      )
    }
'
