#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-}"
ARG="${2:-}"

case "$MODE" in
  volume)
    case "$ARG" in
      raise)       wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
      lower)       wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%- ;;
      +1)          wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1%+ ;;
      -1)          wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1%- ;;
      mute-toggle) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    esac
    ;;
  brightness)
    case "$ARG" in
      +5%|raise)   qs -c nandoroid ipc call brightness increment >/dev/null 2>&1 || brightnessctl set +5% >/dev/null 2>&1 ;;
      5%-|lower)   qs -c nandoroid ipc call brightness decrement >/dev/null 2>&1 || brightnessctl set 5%- >/dev/null 2>&1 ;;
      +1%)         qs -c nandoroid ipc call brightness incrementPrecise >/dev/null 2>&1 || brightnessctl set +1% >/dev/null 2>&1 ;;
      1%-)         qs -c nandoroid ipc call brightness decrementPrecise >/dev/null 2>&1 || brightnessctl set 1%- >/dev/null 2>&1 ;;
      100%)        qs -c nandoroid ipc call brightness setPercent 100 >/dev/null 2>&1 || brightnessctl set 100% >/dev/null 2>&1 ;;
      1%)          qs -c nandoroid ipc call brightness setPercent 1 >/dev/null 2>&1 || brightnessctl set 1% >/dev/null 2>&1 ;;
      *)           [ -n "$ARG" ] && brightnessctl set "$ARG" >/dev/null 2>&1 || true ;;
    esac
    ;;
esac
