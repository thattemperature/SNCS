# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ ... }:

{

  # Forward the parent's evaluated fields, not their input schemas or mergers.
  sncsInternal.helpers.mkForwardedInterfaceModule =
    interface:

    { lib, osConfig, ... }:

    let

      output =
        field: _:
        lib.mkOption {
          type = lib.types.raw;
          readOnly = true;
          default = osConfig.sncs.outputs.${interface.name}.${field};
        };

    in

    {
      options.sncs.outputs.${interface.name} = lib.mapAttrs output interface.outputs;
    };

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
