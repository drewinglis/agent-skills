# Each plugin's skills, as { <plugin> = { <skill> = <path>; }; }.
self:
let
  dirs = path:
    let entries = builtins.readDir path;
    in builtins.filter (name: entries.${name} == "directory") (builtins.attrNames entries);
  attrsFor = names: f: builtins.listToAttrs (map (name: { inherit name; value = f name; }) names);
in
attrsFor (dirs "${self}/plugins") (plugin:
  attrsFor (dirs "${self}/plugins/${plugin}/skills") (skill:
    "${self}/plugins/${plugin}/skills/${skill}"))
