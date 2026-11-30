let
  flake = (import ./default.nix);
  system = builtins.currentSystem;
  lib = flake.lib;

  # The SSH private (user) keys on these hosts will be able to decrypt all secrets
  globalKeyHosts = [ "hurricane" "pulsar" ];
in
with builtins; with lib;
(
  let
    globalKeys = map (host: readFile' (./host + "/${host}/ssh/id_ed25519.pub")) globalKeyHosts;

    hostKeys = (
      mapAttrs'
        (name: type:
          nameValuePair
            name
            (
              filter
                (hasPrefix "ssh-ed25519")
                (
                  mapAttrsToList
                    (name': type': readFile' (./host-key + "/${name}/${name'}"))
                    (
                      filterAttrs
                        (name': type': (hasSuffix ".pub" name'))
                        (readDir (./host-key + "/${name}"))
                    )
                )
            )
        )
        (
          filterAttrs
            (name: type: type == "directory")
            (readDir ./host-key)
        )
    );

    allHostKeys = flatten (mapAttrsToList (host: keys: keys) hostKeys);

    find = dir: map (path: removePrefix "${toString ./.}/" (toString path)) (findModules "" dir);
    genAgeConfig =
      keys: dir:
      warnIf
        (any
          (key: !(hasPrefix "age1pq1" key || hasPrefix "age1tagpq1" key))
          keys
        )
        "Non-post-quantum age recipients found for ${toString dir}"
        (listToAttrs
          (map
            (file:
              nameValuePair
                (if hasSuffix ".age" file then file else "${file}.age")
                { publicKeys = keys; }
            )
            (find dir)
          )
        );
  in
  foldl recursiveUpdate { } (
    [
      (genAgeConfig (globalKeys ++ allHostKeys) ./asset)
    ]
    ++
    (
      mapAttrsToList
        (name: keys:
          genAgeConfig (globalKeys ++ keys) (./host + "/${name}")
        )
        hostKeys
    )
  )
)
