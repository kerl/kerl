#!/bin/sh

# shellcheck disable=SC2250  # Braces are optional here

set -eu

install_dir=$1
erts_bin=
release_targets=${KERL_RELEASE_TARGET:-}

if [ -z "$release_targets" ]; then
    echo "KERL_RELEASE_TARGET must name at least one release target." >&2
    exit 1
fi

for path in "$install_dir"/erts-*/bin; do
    if [ -d "$path" ]; then
        erts_bin=$path
        break
    fi
done

if [ -z "$erts_bin" ]; then
    echo "No erts bin directory found in $install_dir." >&2
    exit 1
fi

if [ ! -x "$install_dir/bin/cerl" ]; then
    echo "No executable cerl found in $install_dir/bin." >&2
    exit 1
fi

for r_type in $release_targets; do
    printf "Checking %s... " "$r_type"
    build_type=$("$install_dir/bin/cerl" -"$r_type" -noshell \
        -eval 'io:format("~s", [erlang:system_info(build_type)]), halt().')
    if [ "$r_type" != "$build_type" ]; then
        echo "nok"
        echo "$r_type != $build_type"
        exit 1
    fi

    if [ "$r_type" != "opt" ]; then
        for executable in "beam.${r_type}.smp" "erl_child_setup.${r_type}"; do
            if [ ! -x "$erts_bin/$executable" ]; then
                echo "nok"
                echo "No executable $erts_bin/$executable found."
                exit 1
            fi
        done
    fi

    if [ "$r_type" = "lcnt" ]; then
        build_type=$("$install_dir/bin/erl" -emu_type lcnt -noshell \
            -eval 'io:format("~s", [erlang:system_info(build_type)]), halt().')
        if [ "$build_type" != "lcnt" ]; then
            echo "nok"
            echo "lcnt != $build_type"
            exit 1
        fi
    fi

    echo "ok"
done
