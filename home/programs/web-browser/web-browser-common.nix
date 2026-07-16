{ inputs, lib, ... }:
let
  inherit (lib.attrsets)
    attrNames
    concatMapAttrs
    filterAttrs
    getAttr
    hasAttr
    mapAttrsToList
    optionalAttrs
    ;
  inherit (lib.lists)
    filter
    foldr
    elemAt
    head
    isList
    singleton
    ;
  inherit (lib.trivial)
    const
    importJSON
    warn
    ;
  inherit (lib.fixedPoints) fix;
  inherit (lib.strings)
    concatStrings
    concatStringsSep
    hasInfix
    isString
    match
    split
    splitString
    ;

  mkStylesheet =
    hostname: css:
    let
      normalize =
        string:
        split "[[:space:]]+" string |> filter (part: isString part && part != "") |> concatStringsSep " ";
    in
    split ''/\*([^*]|\*+[^*/])*\*+/'' css
    |> filter isString
    |> concatStrings
    |> split "([^{}]+)[{]([^{}]*)[}]"
    |> filter isList
    |> map (
      rule:
      let
        selector = normalize (head rule);

        declarations =
          elemAt rule 1
          |> splitString ";"
          |> map normalize
          |> filter (declaration: declaration != "")
          |> map (
            declaration:
            if match ".*![[:space:]]*important" declaration == null then
              "${declaration} !important"
            else
              declaration
          );
      in
      if declarations == singleton "display: none !important" then
        "${hostname}##${selector}"
      else
        "${hostname}##${selector}:style(${concatStringsSep "; " declarations})"
    );

  # UNSLOP
  extensions.consent-o-matic.id = "mdjildafknihdffpkfmmpnpoiajfjnjd";
  extensions.ublock-origin =
    let
      assets = importJSON "${inputs.ublock}/assets/assets.json";

      filterLists =
        (
          assets
          |> filterAttrs (_: spec: (spec.content or null) == "filters" && (spec.group or null) != "regions")
          |> attrNames
          |> filter (name: name != "ublock-experimental")
        )
        ++ [
          "TUR-0"
          "user-filters"

          "https://raw.githubusercontent.com/DandelionSprout/adfilt/refs/heads/master/BrowseWebsitesWithoutLoggingIn.txt"
          "https://raw.githubusercontent.com/DandelionSprout/adfilt/refs/heads/master/ClearURLs%20for%20uBo/clear_urls_uboified.txt"
          "https://raw.githubusercontent.com/DandelionSprout/adfilt/refs/heads/master/LegitimateURLShortener.txt"
          "https://raw.githubusercontent.com/yokoffing/filterlists/refs/heads/main/annoyance_list.txt"
          "https://raw.githubusercontent.com/yokoffing/filterlists/refs/heads/main/click2load.txt"
          "https://raw.githubusercontent.com/yokoffing/filterlists/refs/heads/main/privacy_essentials.txt"
        ];

      filters = [
        # YOUTUBE SHORTS -> WATCH
        ''||youtube.com/shorts/$document,uritransform=/^https:\/\/(?:www\.|m\.)?youtube\.com\/shorts\/([^\/?#]+)/https:\/\/www.youtube.com\/watch?v=\$1/''

        # Embeds do YouTube quebram se bloqueados pelo filtro acima
        "@@||youtube.com/embed/$frame"
        "@@||youtube-nocookie.com/embed/$frame"

        "dolap.com##.fancybox-wrap"

        # OLD REDDIT
        "@@||reddit.com/media$document"
        "@@||reddit.com/mod$document"
        "@@||reddit.com/poll$document"
        "@@||reddit.com/settings$document"
        "@@||reddit.com/topics$document"
        "@@||reddit.com/community-points$document"
        "@@||reddit.com/appeal$document"
        "@@||reddit.com/appeals$document"
        "@@||reddit.com/notifications$document"
        "@@||reddit.com/message/compose/$document"
        "@@||reddit.com/mail^$document"
        "@@||reddit.com/answers^$document"
        "@@||reddit.com/r/subreddit^$document"
        ''@@/^https:\/\/\w*\.?reddit\.com\/r\/[A-Za-z0-9_]+\/s\//$document''
        ''@@/^https:\/\/\w*\.?reddit\.com\/.*[?&]new_reddit=true(?:$|[&#])/$document''

        ''||reddit.com/gallery/$document,uritransform=/^https:\/\/(?:www\.|np\.|amp\.|i\.)?reddit\.com\/gallery\/(.*)/https:\/\/old.reddit.com\/comments\/\$1/''
        ''||reddit.com^$document,uritransform=/^https:\/\/(?:www\.|np\.|amp\.|i\.)?reddit\.com\/(?!gallery\/)/https:\/\/old.reddit.com\//''

        "old.reddit.com##:is(#eu-cookie-policy, #redesign-beta-optin-btn)"
      ];
    in
    {
      id = "blockjmkbacgjkknlgpkjjiijinjdanf";
      preinstalled = true;

      settings.toolbar_pin = "force_pinned";

      policy = {
        toOverwrite.filterLists =
          filter (name: !(hasInfix "://" name || name == "user-filters" || hasAttr name assets)) filterLists
          |> foldr (name: warn "helium: unknown ublock filter list: ${name}") filterLists;

        toOverwrite.filters =
          filters
          ++ mkStylesheet "x.com" /* css */ ''
            /* user avatars */
            [data-testid=tweet] .r-1mrc8m9.r-1awozwy {
              display: none;
            }

            [data-testid^="UserAvatar-Container-"] {
              display: none;
            }

            /* don't hide avatars on profile pages */
            a[href$="header_photo"] + div [data-testid^="UserAvatar-Container-"] {
              display: block;
            }

            /* Original username */
            [data-testid="User-Name"] > :nth-child(1) [dir=ltr],
            [data-testid="notification"] > :nth-child(1) [dir=ltr] a {
              display: none;
            }

            /* Anonymous username */
            [data-testid="User-Name"]::before,
            [data-testid="notification"] > :nth-child(1) span[dir=ltr]::before {
              content: "Anonymous";
              opacity: 1;
              font-weight: bold;
              font-family: "TwitterChirp";
            }

            [data-testid="User-Name"]:hover::before {
              text-decoration: underline;
            }

            /* @handle */
            [data-testid="User-Name"] > :nth-child(2) [tabindex="-1"] {
              display: none;
            }

            /* "Replying to" message in tweet box */
            .r-gu64tb button > span {
              font-size: 0;
            }

            .r-136ojw6.r-1wbh5a2 button::after {
              font-size: inherit;
              content: "Anonymous";
              color: inherit;
            }

            /* "Replying to" in tweets and notifs */

            [id^="id__"][dir=ltr] a[dir=ltr] {
              font-size: 0;
            }

            [id^="id__"][dir=ltr] a[dir=ltr]::after {
              font-size: 1rem;
              content: "Anonymous";
              color: inherit;
            }
          '';

        userSettings = [
          [
            "userFiltersTrusted"
            "true"
          ]
        ];
      };
    };

  # YOUTUBE
  extensions.dearrow.id = "enamippconapkdmgfgjchkhakpfinmaj";
  extensions.sponsorblock.id = "mnjggcdmjocbbbhaepdhchncahnbgone";

  # VISUALS
  extensions.dark-reader.id = "eimadpbcbfnmbkopoojfekhnkhdbieeh";
  extensions.stylus.id = "clngdbkpkpeebahjckkjfobafhncgmne";
  extensions.refined-github.id = "hlepfoohegkhhmjieoechaddaejaokhf";

  # NAVIGATION
  extensions.violentmonkey = {
    id = "jinjaccalgkegednnccohejagnlnfdag";

    preferences.user_scripts_enabled = true;
  };
  extensions.vimium-c.id = "hfjbmagddngcpeloejdejnfgbamkjaeg";

  # SERVICES
  extensions.floccus.id = "fnaicdffflnofjppbagibeoednhnbjhg";
  extensions.kagi.id = "cdglnehniifkbagbbombnjghhcihifij";
  extensions.kagi-privacy-pass = {
    id = "mendokngpagmkejfpmeellpppjgbpdaj";
    settings.toolbar_pin = "force_pinned";
  };
  extensions.keepassxc-browser = {
    id = "oboonakemofpalcgghocfoadofidjkkk";

    settings.toolbar_pin = "force_pinned";

    policy.settings = fix (settings: {
      autoFillRelevantCredential = true;

      defaultGroup = "Web";
      defaultPasskeyGroup = settings.defaultGroup;

      downloadFaviconAfterSave = true;
      passkeys = true;

      useCompactMode = true;
      useMonochromeToolbarIcon = true;
      usePasswordGeneratorIcons = true;
    });
  };

  policy = {
    # EXTENSIONS
    ExtensionInstallBlocklist = singleton "*";

    ExtensionInstallAllowlist = policy.ExtensionInstallForcelist;
    ExtensionInstallForcelist =
      extensions
      |> filterAttrs (_: extension: !(extension.preinstalled or false))
      |> mapAttrsToList (const <| getAttr "id");

    ExtensionInstallSources = singleton "https://services.helium.imput.net/*";

    ExtensionSettings =
      extensions
      |> concatMapAttrs (
        _: extension: optionalAttrs (extension ? settings) { ${extension.id} = extension.settings; }
      );

    "3rdparty".extensions =
      extensions
      |> concatMapAttrs (
        _: extension: optionalAttrs (extension ? policy) { ${extension.id} = extension.policy; }
      );

    DefaultBrowserSettingEnabled = false;

    DeveloperToolsAvailability = 1;

    BatterySaverModeAvailability = 0;

    # Restrito pela Chromium upstream a dispositivos geridos (AD/Cloud
    # Management); sem efeito em máquina pessoal, mas inofensivo manter.
    RestoreOnStartup = 1;

    # BOOKMARKS
    ManagedBookmarks =
      let
        mkFolder = name: children: { inherit name children; };

        mkBookmark = name: url: { inherit name url; };

        mkScriptlet =
          name: javascript:
          mkBookmark name (
            "javascript:"
            + "{${javascript}}"
            + /* javascript */ ''
              void undefined;
            ''
          );
      in
      [
        { toplevel_name = "Tools"; }

        (mkFolder "Archive" [
          (mkFolder "Wayback" [
            (mkScriptlet "View" /* javascript */ ''
              window.open("https://web.archive.org/web/*/" + location.href);
            '')
            (mkScriptlet "Save" /* javascript */ ''
              window.open("https://web.archive.org/save/" + location.href);
            '')
          ])
          (mkFolder "Archive.is" [
            (mkScriptlet "View" /* javascript */ ''
              window.open("https://archive.ph/newest/" + location.href);
            '')
            (mkScriptlet "Save" /* javascript */ ''
              window.open("https://archive.ph/?run=1&url=" + encodeURIComponent(location.href));
            '')
          ])
        ])

        (mkFolder "Reverse Image" (
          let
            mkReverse =
              name: prefix:
              mkScriptlet name /* javascript */ ''
                document.addEventListener("click", function handler(event) {
                  let image = event.target.closest("img");
                  if (!image) return;

                  event.preventDefault();
                  event.stopPropagation();
                  document.removeEventListener("click", handler, true);

                  window.open("${prefix}" + encodeURIComponent(image.src));
                }, true);
              '';
          in
          [
            (mkReverse "Yandex" "https://yandex.com/images/search?rpt=imageview&url=")
            (mkReverse "Google Lens" "https://lens.google.com/uploadbyurl?url=")
            (mkReverse "Bing" "https://www.bing.com/images/search?view=detailv2&iss=sbi&q=imgurl:")
            (mkReverse "TinEye" "https://www.tineye.com/search?url=")
          ]
        ))

        (mkFolder "Nuke" [
          (mkScriptlet "Sticky Elements" /* javascript */ ''
            document.querySelectorAll("body *").forEach((element) => {
              let position = getComputedStyle(element).position;
              if (position === "fixed" || position === "sticky") element.parentNode.removeChild(element);
            });

            document.documentElement.style.overflow = "auto";
            document.body.style.overflow = "auto";
          '')

          (mkScriptlet "Copy Paste Restrictions" /* javascript */ ''
            ["copy", "cut", "paste", "selectstart", "contextmenu", "dragstart"].forEach((eventName) => {
              document.addEventListener(eventName, (event) => event.stopPropagation(), true);
            });

            document.querySelectorAll("*").forEach((element) => {
              element.style.userSelect = "auto";
              element.style.webkitUserSelect = "auto";
            });
          '')
        ])

        (mkFolder "Toggle" (
          let
            mkIndication = text: /* javascript */ ''
              let indication = document.body.appendChild(document.createElement("div"));
              indication.textContent = ${text};

              Object.assign(indication.style, {
                position: "fixed",
                top: "0",
                left: "0",

                zIndex: "calc(infinity)",

                padding: "8px 16px",
                borderRadius: "8px",

                colorScheme: "light dark",
                background: "Canvas",
                color: "CanvasText",
                font: "14px/1 system-ui",

                pointerEvents: "none",
              });

              indication.animate(
                [
                  { opacity: 1, offset: 0.6, easing: "cubic-bezier(0.4, 0, 0.2, 1)" },
                  { opacity: 0, offset: 1 },
                ],
                { duration: 1500, fill: "forwards" },
              )
              .finished
              .then(() => indication.remove());
            '';
          in
          [
            (mkScriptlet "Password Inputs" /* javascript */ ''
              let shown = false;

              document.querySelectorAll("input").forEach((input) => {
                if (input.type === "password") {
                  input.dataset.wasPassword = "";
                  input.type = "text";
                  shown = true;
                } else if ("wasPassword" in input.dataset) {
                  delete input.dataset.wasPassword;
                  input.type = "password";
                }
              });

              ${mkIndication /* js */ ''"Passwords " + (shown ? "shown" : "hidden")''}
            '')

            (mkScriptlet "Design Mode" /* javascript */ ''
              document.designMode = document.designMode === "on" ? "off" : "on";

              ${mkIndication /* js */ ''"Design mode " + document.designMode''}
            '')
          ]
        ))
      ];

    # SEARCH
    DefaultSearchProviderEnabled = true;
    DefaultSearchProviderName = "Kagi";
    DefaultSearchProviderSearchURL = "https://kagi.com/search?q={searchTerms}";
    DefaultSearchProviderSuggestURL = "https://kagi.com/api/autosuggest?q={searchTerms}";
    SearchSuggestEnabled = true;

    SiteSearchSettings = [
      {
        name = "Lib.rs";
        shortcut = "!rs";
        url = "https://lib.rs/search?q={searchTerms}";
      }
      {
        name = "Searchix";
        shortcut = "!no";
        url = "https://searchix.ovh/?query={searchTerms}";
      }
    ];
  };

  preferences = {
    helium.completed_onboarding = true;
    helium.services.user_consented = true;

    helium.browser.layout = 2; # Vertical.
    helium.browser.rounded_frame = false;

    helium.browser.new_tab_next_to_active = true;

    bookmark_bar.show_on_all_tabs = true;
    bookmark_bar.show_tab_groups = false;

    download.prompt_for_download = true; # Ask where to save each time.

    # `extensions.settings` is HMAC-tracked. Writing it externally trips Chromium's reset popup warning.
    # No policy equivalent for per-extension incognito. Toggle manually in helium://extensions for now.
    #
    # extensions.settings =
    #   extensions |> concatMapAttrs (_: extension: { ${extension.id}.incognito = true; });
  };
in
{
  inherit policy preferences extensions;
}
