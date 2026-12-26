{ ... }:

{

  sncsInternal.helpers.mkLocalInterfaceModule =
    interface:

    { lib, config, ... }:

    let

      inputs = config.sncs.inputs.${interface.name} or { };

      input = _: field: lib.mkOption { inherit (field) type; };

      output =
        _: field:
        lib.mkOption {
          inherit (field) type;
          readOnly = true;
          default = field.value inputs;
        };

    in

    {
      options.sncs = {
        inputs.${interface.name} = lib.mapAttrs input interface.inputs;
        outputs.${interface.name} = lib.mapAttrs output interface.outputs;
      };
    };

}
