def ts:
  now | localtime | strftime("%H:%M:%S");

def secs:
  if type == "number" then ((. * 10 | round) / 10 | tostring) else . end;

def indent_multiline($first_prefix; $text):
  ($text | sub("\n+$"; "")) as $clean
  | ($clean | split("\n")) as $lines
  | if ($lines | length) == 0 then ""
    elif ($lines | length) == 1 then "\($first_prefix)\($lines[0])"
    else
      "\($first_prefix)\($lines[0])\n"
      + ($lines[1:] | map("            " + .) | join("\n"))
    end;

def key_param($p):
  if ($p | type) != "object" then ""
  else
    ($p.CommandLine // $p.Path // $p.AbsolutePath // $p.TargetFile // $p.Query // $p.Url // null) as $v
    | if $v != null and ($v | tostring) != "" then ($v | tostring)
      elif ($p | length) > 0 then (($p | tojson) | .[0:120])
      else ""
      end
  end;

def cmd_tail_lines($output):
  ($output | split("\n"))
  | map(select(length > 0))
  | map(select((test("^Command exited with code -?[0-9]+\\.?$") | not) and (. != "Command output:")))
  | .[-5:];

def render_tool($s; $t):
  ($s.tool_name // $s.tool_info.name // "tool") as $tool
  | ($s.tool_info.parameters // {}) as $params
  | key_param($params) as $param
  | ($s.state // "") as $st
  | ($s.duration_seconds | if . != null then " (\(secs)s)" else "" end) as $dur
  | if $st == "ACTIVE" then
      if $tool == "run_command" then "\($t)  ▶ $ \($param)"
      elif $param != "" then "\($t)  ▶ \($tool) \($param)"
      else "\($t)  ▶ \($tool)"
      end
    elif $st == "DONE" then
      if $tool == "run_command" then
        (($s.tool_info.output // "") | tostring) as $output
        | (try ($output | capture("exited with code (?<code>-?[0-9]+)")) catch null) as $m
        | (if $m != null then ($m.code | tonumber) else null end) as $code
        | (if $code == null or $code == 0 then "✓" else "✗" end) as $mark
        | (if $code != null then " → exit \($code)" else "" end) as $exit_str
        | cmd_tail_lines($output) as $tail
        | "\($t)  \($mark) $ \($param)\($exit_str)\($dur)"
          + (if ($tail | length) > 0 then "\n" + ($tail | map("            " + .) | join("\n")) else "" end)
      else
        "\($t)  ✓ \($tool)" + (if $param != "" then " \($param)" else "" end) + $dur
      end
    else
      (($s.error // $s.tool_info.error // $s.tool_info.output // $s.message // "") | tostring | sub("\n+$"; "")) as $err
      | "\($t)  ✗ \($tool)"
        + (if $param != "" then " \($param)" else "" end)
        + " [\($st)]"
        + (if $err != "" then
             ($err | split("\n") | map(select(length > 0))) as $elines
             | if ($elines | length) <= 1 then " " + ($elines[0] // "")
               else "\n" + ($elines | map("            " + .) | join("\n"))
               end
           else ""
           end)
    end;

foreach inputs as $line (
  { buffers: {}, printed_text: false, out: null };

  ($line | try fromjson catch null) as $obj
  | if ($obj | type) != "object" or ($obj | has("event") | not) then
      .out = $line
    else
      (ts) as $t
      | ($obj.event) as $ev
      | if $ev == "init" then
          ($obj.conversation_id // $obj.init.conversation_id // "?") as $cid
          | .out = "\($t)  agy started · conversation \($cid)"
        elif $ev == "step_update" then
          ($obj.step_update // $obj) as $s
          | ($s.step_type // "") as $stype
          | ($s.state // "") as $st
          | if $stype == "user_input" then
              .out = null
            elif $stype == "tool" then
              .out = render_tool($s; $t)
            elif $stype == "agent_response" then
              (($s.step_index // 0) | tostring) as $idx
              | (($s.text_delta // $s.text // "") | tostring) as $delta
              | ((.buffers[$idx] // "") + $delta) as $acc
              | if $st == "DONE" then
                  .buffers |= del(.[$idx])
                  | if ($acc | sub("\n+$"; "")) != "" and (($acc | gsub("[\\s]+"; "")) != "") then
                      .printed_text = true
                      | .out = indent_multiline("\($t)  agy: "; $acc)
                    else
                      .out = null
                    end
                else
                  .buffers[$idx] = $acc
                  | .out = null
                end
            else
              .out = "\($t)  · \($ev) \(($obj | tojson) | .[0:200])"
            end
        elif $ev == "result" then
          ($obj.result // $obj) as $r
          | (($r.response // "") | tostring | sub("\n+$"; "")) as $resp
          | ($r.status // "DONE") as $status
          | (($r.duration_seconds // "?") | secs) as $dur
          | (if $r.usage.total_tokens != null then " · \($r.usage.total_tokens) tokens" else "" end) as $tok
          | "\($t)  ■ \($status) in \($dur)s\($tok)" as $summary
          | if (.printed_text | not) and (($resp | gsub("[\\s]+"; "")) != "") then
              .printed_text = true
              | .out = indent_multiline("\($t)  agy: "; $resp) + "\n" + $summary
            else
              .out = $summary
            end
        else
          .out = "\($t)  · \($ev) \(($obj | tojson) | .[0:200])"
        end
    end;

  select(.out != null) | .out
)
