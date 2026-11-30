let
  flake = (import ./default.nix);
  system = builtins.currentSystem;
  lib = flake.lib;

  # A new post-quantum age keypair can be generated with
  # nix shell nixpkgs#age -c age-keygen -pq -o /var/lib/agenix.key
  # chmod 0600 /var/lib/agenix.key

  # To protect dev keys with a password:
  # mkdir -p ~/.config/age
  # nix shell nixpkgs#age -c age-keygen -pq -o /tmp/age-identity
  # nix run nixpkgs#age -- -p -o ~/.config/age/identity.age /tmp/age-identity
  # chmod 0600 ~/.config/age/identity.age
  # rm /tmp/age-identity

  # All secrets are also encrypted for these pubkeys
  devKeys = [
    # pulsar
    "age1pq1w6gy22ghyptex6m07px82kmf0sjpzmukd9pcvcp5hfvtesgvyvv6u428xyj3t8g6svjdas3nypzetk3qy5hwkwwgts5hm3duq94katdu3v9e8y7nctq6pwput5nq09snhrhny00x4pxzz5xw65ae48dfpyh4n2p3h39gfcpny5ek8c8q356599g3wa2zdfdj75j4n5j6jgfnye3nq5s3nwfg0sqr4s925kmqcns5r2227xnwzvqjnpqqeljtvdln2x39ffdyufj4ncs2tplef8aq5pacycjlejv27zyx9kxmexjdh9mr7zm0wzw9fguz0gewx6p78xyd2yu65hwzthxjdu8r2wry7q7nvkufx62kepa2q0vjg6ajuk0advauzdg4hlhqv2zhkrp9zxkpq7cvlkd3jk9rymr2n0vjf3jl5gv99s2mhttp3zp2hq8sx5zc3lrw2sc9mza6gsl5ceydt0qzqw5z76rhk4lmt5mcyjf8w2kp93vzp8ffhxmuq9auv4f455qmmuz0dr3tptk626auk83hav5su4n553jfnvz9psu22a78wefkcfppp05twqr4ey49cnehca7qplrm674jgyw94vn3yh4c250egj9hala6yqcn44h7pf0gyjhes2mdm9z39pp9dcey3s2x73pselxgdjvyulfrsqqqddshu4ch00xtyftvrae6j9mxpdamg4zavautuzgs497z4lf4pj5tty7xl7f9h8y26kh65z8xsd56gqjxx9pyqwu3j5fvgtn3jsu65zmkwz5p45m3xgrz9u5jwzatqnpj5fs8a7yzu5qne8x700vqtj6vx3j4hdz803k9k62y9fadtqwu7svgnsyph6l5nsw72gt2g26yyxyp4g2qfwe2klkx5239yfaxdzascewzaldtjuyqw3ukns33s75dhgtc24hy80zqt5pxzc70qyjh9yxyn9j9xlgd5kjuk97284kyqg5xxxyt2raf9saa74j02vsnxhkqzwgs83cxpv4s7d7e33sqsgnj5nw6qsz9vxkv6l9q0s4ak46t69tjzqhzrv06g63w2gsx8rckxl6zwdqxe08g2ehrj5z5ls6ucpfvs49uzv0kx738qq9ez4jz3yxg4j6ufqafmpwym4e05f9zlun9jz9pryca7eldnuqjknerng4u9n9ytn9m8dz6safuqemjukqnec668sw9hq8zlzycx7xfrs3squaxyccmrjm7cq6jafm8aacjglmtvryw0sjdj237rggxkuagp5ddn94yads3nytmece5sx6tkm3pjlyfvx5cleft53ah36emgqqxt2p256t3j949z3m43e8r2zl8gvxyw0zqfnpfv3mv46cptcx3pr9sjwr7cfahsacrvzlggcknzttslxdqxcrvygyk80wx8xzp09qrzj0c2e9h00fcn2nujnqey6rhkn9qlgfkr09yp9x9smsevz9rysg5t770lutp5ut49xz7wrrgzutylvfhtjujnvzns68e5ekcw93072ml5ryr0ps39rr4ejmssvfywc7yssxgkwc3vh9m89d2q7dgxdpwm3r6mvf9xvycpz7qscddeuqh0znqlumgrfqkdwfy82vjxdzm48upws420an4zk3dkpw4wgd3a4w2f8wth4j2d3zuazjpfxakpnv9g9shflrdxg7usu60pcvqt0dp3s2v2aghs69tzzgqqld7dasjz5reg67mcd40x926jquyqtakv07yg8klevu2xj6yxtpp4n3eguduwuyue30jq7v3335jtjqmun68tq0xc9xe88r30f5v4fnrskx4p868qulkhjzpjln5vzvyvn5dks6jsd8y88ku65uql8jy8p5t55zcsrk34qv8ma959073fxy4av6qra423sw2nrznep82cnm6xpe0kd0jy765awka2gmmxr89"

    # recovery
    "age1pq1qm6gtmq39v50eda2d3k8nj5ynm54scpmcavw52yzf9wteykr80yz9fl332ud0t5x9s6zdgqpcgsky0px4xeldr27aphk2guvs7jsuju8g5sqhfmm5g77y9kyvlxpv5gfnquqwqvfx7p7rusnmg4gsl64qmqnttql63andffysaexw8dqtrz4c84aq4tym3tjh76pyxcjkhl4gu8nwq6sxf4z3gs3a3crcrd7et2nlwyn4z9f0cc8vx94pn0wy3ma7fa77l943panfj7p2zn0kemq5p2nkz9y0rg4q95myj860jwjy7lex89l5vqym2c99640z3vwkhzaev6ur9ym4f3mqluj0gsq8wj4a9s9frjev5k5p8fqhtq9s9fayg453m48vmx9yrlj2440pjqenty026sjws7f4jpm2sprpddntpa5vjs4qefk2axaswaypjyn2fset0jqdlljc82l2df55cxghw94fxw29ep2vmfcefzy78pnlyv8j262f56nzdmdnvmp8sftzzrm9asp5l7u3qtdfq6mesg4cu5xmwwp7s3u0fz583lz2hzsd8yfztux9w8qhu7evumg2az4ynptshpkv4eekfuaknd9c3hz7yzftsftf296n57gn8av4sdvanrqftvumt4ntsmtj55vp94zmua67sft8gkvq9e8yat0avt003e2y4y50cvuj7vuc7sg6f0c0xsprsuhz4ft99vpkf54dg5w0sq5hhd92mdnr995y70pdgsjx7afhxc85l3j20yn3pafa9cr5a408rj68738x8xnpwwpcqgy45fzm2fkp4fxq6q62e0fatzkep5kf22ntexzh5tynj9wmjsy3wyxdxsf3gzfnhkcxvg5fw9khyw2qagx3d5z34tj230qv2s7rx2fvlm4vspzh86zp2w65rxfeztqytazvnk44wp4yfrl7pedl65ern6z5tvfwgnwq5k69q03hqega4ygvmfvx93h4nmj2er9elxyfx4sfsfq0qgwjgu9jzuswnyn7re6jm8fqrsffrdlw5yxmnrlt4g85rkq5nx6kr0f5pu3pzqa08ntlar4nnr0cepdgkrz734ajkm9cs5339k34v2r6ckj867vpc2rcxp9kejk5dqkw5kcdvnk4j4ucrpzwf9e2anlfdv2gwuqu3pgz895da0rx5lr79pfggu8lge60lcjej96xtdzad6m3xtpc7tetj3jnhyk2j8mpxzjfkg347njk7ly3trs2n4f7k5vc66ukw4rf8sn4ddwevddwwudqqnmckerju3n04qqzl023q6pk53mpmqun5vzgym9stx7676v9p3qj3rmynm4yh4wpjm3yjfvfv2mu9dy35yhx9yv3d559v9xnz9u2udul46p3jk2x7mr3wlnmvrm2s5sd6nk8jdqdt6drrzukjf2uv7rde0995r23x4my70zxkjps24pztmjyn5jdxdmudl7ysg3dl5gjpsr5002w2rclw9zp0r2cnm2k73hdrc5xnrqa20zr29qdkmx9uph8hgtysw7cg3l3c5ylke3u3yyyfq6ypnptwquwqgr8vgnn6xxwdf7jtet7uakgyq5t22k0646hqkdnv8x6jhwuay5fey2lcmp5p2ced4vhscuwl98mvmccc7ys2z9j79f0zhw67yujh58yg65qgnkf0l8qen5ezw27mqxhsux46kawgfn6dhpn44fa2mhkfuvt4g4hrmc7cv595yq8z2rvnr3p28gj3nesf0yczv569dc55d3dvx2ppqhgwgt656f4kphu89jt9jht9g60f6x4jn7g7jsygnktg69w5czw58j0t3jpugmv2l04ewkaq9xpp909dnhkfrcml5ae4vrsae85ue4xx4wpm2fexls6qrwwd4nr88ged2a56g4wpyd9qjx8yjd3zyxzngm05cn6chr"
  ];
in
with builtins; with lib;
(
  let
    hostKeys = mapAttrs'
      (name: _:
        nameValuePair
          name
          [ (readFile' (./host + "/${name}/agenix.pub")) ]
      )
      (filterAttrs
        (name: type: type == "directory" && pathExists (./host + "/${name}/agenix.pub"))
        (readDir ./host)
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
      (genAgeConfig (devKeys ++ allHostKeys) ./asset)
    ]
    ++
    (
      mapAttrsToList
        (name: keys:
          genAgeConfig (devKeys ++ keys) (./host + "/${name}")
        )
        hostKeys
    )
  )
)
