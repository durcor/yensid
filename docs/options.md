## yensid\.builder\.enable



Whether to enable remote building…



*Type:*
boolean



*Default:*
` false `



*Example:*
` true `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder.nix)



## yensid\.builder\.caCertLocation

Where the CA signature lives



*Type:*
string *(read only)*



*Default:*
` "/etc/ssh/ssh_host_ed25519_key-cert.pub" `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder.nix)



## yensid\.builder\.caDomain



The domain or IP address of the CA\.



*Type:*
string

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder.nix)



## yensid\.builder\.caHostKey



The public key of the CA server



*Type:*
absolute path

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder.nix)



## yensid\.builder\.clientAuthorizedKeyFiles



A list of authorized public ssh-key files that should be allowed to build on this machine



*Type:*
list of absolute path



*Default:*
` [ ] `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder.nix)



## yensid\.builder\.name



The name used for this builder in the SSH module\.



*Type:*
string

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder.nix)



## yensid\.builder\.sshClientKey



Path of the client key to use to SSH into the CA\.



*Type:*
string

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/builder.nix)



## yensid\.ca\.enable



Whether to enable certificate authority functionality\.



*Type:*
boolean



*Default:*
` false `



*Example:*
` true `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/ca\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/ca.nix)



## yensid\.ca\.builders



The list of builders\.



*Type:*
attribute set of (submodule)

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/ca\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/ca.nix)



## yensid\.ca\.builders\.\<name>\.sshPubKeyFile



Path to the builder’s public SSH key\.



*Type:*
absolute path

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/ca\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/ca.nix)



## yensid\.proxy\.enable



Whether to enable proxying Nix builds\.



*Type:*
boolean



*Default:*
` false `



*Example:*
` true `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy.nix)



## yensid\.proxy\.builders



An attrset of builders\.



*Type:*
attribute set of (submodule)

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy.nix)



## yensid\.proxy\.builders\.\<name>\.ip



IP address of builder



*Type:*
string

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy.nix)



## yensid\.proxy\.builders\.\<name>\.port



The port to use when connecting to the builder\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*
` 22 `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy.nix)



## yensid\.proxy\.loadBalancing\.luaFile



Path to a lua file to load\. It should register a fetch named ‘custom-strategy’



*Type:*
null or absolute path



*Default:*
` null `



*Example:*

```
pkgs.writeText "test.lua" ''
  core.register_fetches('custom-strategy', function(txn)
    return "name-of-backend"
  end)
''

```

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy.nix)



## yensid\.proxy\.loadBalancing\.strategy



How to load balance between builders\. The ‘custom’ option can be used to write your own logic in lua\.



*Type:*
string matching the pattern leastconn or string matching the pattern roundrobin or string matching the pattern source or string matching the pattern custom



*Default:*
` "leastconn" `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/proxy.nix)



## yensid\.scheduler\.enable



Whether to enable derivation-aware Nix build scheduling\.



*Type:*
boolean



*Default:*
` false `



*Example:*
` true `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders



Backend builders that the scheduler’s Nix daemon may delegate builds to\.



*Type:*
attribute set of (submodule)



*Default:*
` { } `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.hostName



Hostname of the backend builder\.



*Type:*
string

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.mandatoryFeatures



Features mandatory for this backend builder\.



*Type:*
list of string



*Default:*
` [ ] `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.maxJobs



Number of concurrent jobs this backend builder supports\.



*Type:*
signed integer



*Default:*
` 1 `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.speedFactor



Relative speed of this backend builder\.



*Type:*
signed integer



*Default:*
` 1 `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.sshKey



Path to the private SSH key the scheduler uses for this backend builder\.



*Type:*
null or string



*Default:*
` null `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.sshUser



SSH user to use when connecting to the backend builder\.



*Type:*
string



*Default:*
` "builder-ssh" `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.supportedFeatures



Features supported by this backend builder\.



*Type:*
list of string



*Default:*
` [ ] `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.builders\.\<name>\.systems



System types the backend builder can execute derivations on\.



*Type:*
list of string

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.clientAuthorizedKeyFiles



A list of authorized public SSH key files that should be allowed to copy store paths to this scheduler and submit derivations for realization\.



*Type:*
list of absolute path



*Default:*
` [ ] `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.copyUser



SSH user used by clients for Nix store copies to and from this scheduler\.



*Type:*
string



*Default:*
` "builder-ssh" `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)



## yensid\.scheduler\.submitUser



SSH user used by clients to submit already-copied derivations for realization on this scheduler\.



*Type:*
string



*Default:*
` "yensid-submit" `

*Declared by:*
 - [/nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler\.nix](file:///nix/store/n3xp360fc6irz7sawyz749sk6lq3vqbg-source/modules/scheduler.nix)


