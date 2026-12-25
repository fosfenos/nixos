final: prev:
let
  inherit (prev.attrsets)
    attrNames
    attrValues
    getAttrFromPath
    isAttrs
    mapAttrs
    removeAttrs
    setAttrByPath
    ;
  inherit (prev.lists)
    all
    concatLists
    concatMap
    init
    last
    length
    optional
    optionals
    reverseList
    singleton
    ;
  inherit (prev.modules) mkMerge;
  inherit (prev.path) removePrefix;
  inherit (prev.path.subpath) components;
  inherit (prev.strings)
    concatStringsSep
    hasPrefix
    hasSuffix
    removeSuffix
    splitString
    ;
  inherit (prev.trivial) const isFunction throwIf;
  inherit (prev.types)
    addCheck
    attrsOf
    coercedTo
    listOf
    strMatching
    ;

  octet = "(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])";

  rootPath = [
    "flake"
    "dns"
  ];

  mountTree =
    file: origin: fqdn: attrs:
    let
      writeRecord = optional (fqdn != origin) {
        inherit file;
        from = origin;
        to = fqdn;
      };
    in
    if !isAttrs attrs then
      {
        configs = singleton <| setAttrByPath (rootPath ++ fqdn) attrs;
        parentWrites = writeRecord;
      }
    else
      let
        local = removeAttrs attrs <| singleton "PARENT";
        parent =
          if attrs ? PARENT then
            throwIf (length fqdn <= 1) "`PARENT` cannot ascend to the DNS root (in '${file}')."
            <| mountTree file origin (init fqdn) attrs.PARENT
          else
            {
              configs = [ ];
              parentWrites = [ ];
            };
        hasLocal = attrNames local != [ ];
      in
      {
        configs = parent.configs ++ optional hasLocal (setAttrByPath (rootPath ++ fqdn) local);
        parentWrites = parent.parentWrites ++ optionals hasLocal writeRecord;
      };
in
{
  dns = {
    # Bottom-up over `_CHILDREN`: `function` gets a node and its children, already folded.
    foldTree =
      function:
      let
        walk = node: function node (node._CHILDREN |> mapAttrs (const walk));
      in
      walk;

    concatMapTree =
      function:
      final.dns.foldTree (node: children: function node ++ (concatLists <| attrValues children));

    # Derives a root-first FQDN from a `.mod.nix` path under `root`.
    # Segments starting with `_` are transparent (aspect files/dirs); dots collapse labels.
    parsePath =
      root: file:
      let
        rel = removePrefix root file;
        parts = components rel;
        filename = last parts;
        stem =
          throwIf (!hasSuffix ".mod.nix" filename) "'${rel}' does not end in '.mod.nix'."
          <| removeSuffix ".mod.nix" filename;
        parseSegment =
          segment:
          if hasPrefix "_" segment then
            [ ]
          else
            segment
            |> splitString "."
            |> map (
              label:
              throwIf (!final.types.dns.label.check label) "Invalid DNS label '${label}' in '${rel}'." label
            );
      in
      init parts ++ singleton stem |> concatMap parseSegment;

    # Mounts a DNS module file at `fqdn`, supporting `PARENT` routing and passing `node`.
    mount =
      fqdn: file:
      let
        raw = import file;
        fileName = toString file;
      in
      {
        _file = file;
        key = fileName;

        imports = singleton (
          args@{ config, ... }:
          let
            node = getAttrFromPath (rootPath ++ fqdn) config;
            body = if isFunction raw then raw (args // { inherit node; }) else raw;
            mounted = mountTree fileName fqdn fqdn body;
          in
          {
            _file = file;
            config =
              mkMerge
              <|
                mounted.configs
                ++ optional (mounted.parentWrites != [ ]) {
                  _dnsParentWrites = mounted.parentWrites;
                };
          }
        );
      };
  };

  types = prev.types // {
    dns = {
      # Uppercase is reserved for record types and derived options.
      label = strMatching "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?";

      # Rendered like `HOSTNAME`: `sibila.home.arpa`, without the trailing dot.
      hostname = strMatching "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)*";

      # Root first: `sibila.home.arpa` is `[ "arpa" "home" "sibila" ]`.
      # Eagerly checks elements so `coercedTo name singleton (listOf name)` does not wrap a list of names.
      name = addCheck (listOf final.types.dns.label) (all final.types.dns.label.check) // {
        render = labels: "${labels |> reverseList |> concatStringsSep "."}.";
      };

      rrset = elemType: coercedTo elemType singleton (listOf elemType);

      ipv4 = strMatching "${octet}\\.${octet}\\.${octet}\\.${octet}";
      ipv6 = strMatching "[0-9a-fA-F:]+";

      # A misspelled option (e.g. `SYSTME`) is a type error, not a new child.
      # Strict in its names, so a child defined under `mkIf false` does not exist.
      children =
        elemType: addCheck (attrsOf elemType) (attrs: all final.types.dns.label.check (attrNames attrs));
    };
  };
}
