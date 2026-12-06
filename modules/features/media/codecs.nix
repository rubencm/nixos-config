# Feature `media/codecs`: GStreamer 1.0 multimedia codecs, FFmpeg (`gst-libav`), VA-API (`gstva`), and PipeWire plugins
{...}: {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.media.codecs;
  in {
    options.media.codecs.enable = lib.mkEnableOption "GStreamer multimedia codecs and VA-API/PipeWire plugins";

    config = lib.mkIf cfg.enable {
      # Full GStreamer 1.0 codec + VA-API (`gstva` in `gst-plugins-bad`) + PipeWire suite
      # (used by GNOME Sushi preview, Nautilus thumbnailers, WebKitGTK, and GTK multimedia apps)
      environment.sessionVariables.GST_PLUGIN_SYSTEM_PATH_1_0 = lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" (
        (with pkgs.gst_all_1; [
          gstreamer
          gst-plugins-base
          gst-plugins-good
          gst-plugins-bad
          gst-plugins-ugly
          gst-libav # FFmpeg decoders (H.264, H.265/HEVC, AV1, AAC, AC3, etc.)
        ])
        ++ [pkgs.pipewire]
      );
    };
  };
}
