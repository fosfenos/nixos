ulimit --file-descriptor-count hard

$env.config.hooks.pre_execution = $env.config?.hooks?.pre_execution? | default [] | append [
  {||
    commandline
    | str trim
    | if ($in | is-not-empty) { print $"(ansi title)($in) — nu(char bel)" }
  }
]

$env.config.table.missing_value_symbol = $"(ansi magenta_bold)nope(ansi reset)"

$env.config.datetime_format.normal = $"(ansi blue_bold)%Y(ansi reset)(ansi yellow)-(ansi blue_bold)%m(ansi reset)(ansi yellow)-(ansi blue_bold)%d(ansi reset)(ansi black)T(ansi magenta_bold)%H(ansi reset)(ansi yellow):(ansi magenta_bold)%M(ansi reset)(ansi yellow):(ansi magenta_bold)%S(ansi reset)"

# Create a directory and cd into it.
def --env mc [path: path]: nothing -> nothing {
  mkdir $path
  cd $path
}

# `which`, but with the paths of externals canonicalized.
def realwhich [
  ...applications: string
  --all (-a) # List all executables.
]: nothing -> table {
  which ...$applications --all=$all
  | update path {|row| match $row.type {
    "external" => { $row.path | path expand }
    _ => $row.path
  } }
}
