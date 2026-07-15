// SPDX-License-Identifier: (GPL-2.0-or-later OR BSD-2-Clause)

const std = @import("std");

const libfdt_sources = [_][]const u8{
    "fdt.c",
    "fdt_addresses.c",
    "fdt_check.c",
    "fdt_empty_tree.c",
    "fdt_overlay.c",
    "fdt_ro.c",
    "fdt_rw.c",
    "fdt_strerror.c",
    "fdt_sw.c",
    "fdt_wip.c",
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const libfdt_module = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    libfdt_module.addIncludePath(b.path("libfdt"));
    libfdt_module.addCMacro("FDT_ASSUME_MASK", "0");
    libfdt_module.addCSourceFiles(.{
        .root = b.path("libfdt"),
        .files = &libfdt_sources,
        .flags = &.{"-std=gnu11"},
    });

    const libfdt = b.addLibrary(.{
        .name = "fdt",
        .linkage = .static,
        .root_module = libfdt_module,
    });
    libfdt.installHeader(b.path("libfdt/fdt.h"), "fdt.h");
    libfdt.installHeader(b.path("libfdt/libfdt.h"), "libfdt.h");
    libfdt.installHeader(b.path("libfdt/libfdt_env.h"), "libfdt_env.h");
    b.installArtifact(libfdt);

    const smoke_source = b.addWriteFiles().add("libfdt-smoke-test.c",
        \\#include <libfdt.h>
        \\#include <stdint.h>
        \\#include <string.h>
        \\
        \\int main(void)
        \\{
        \\    unsigned char blob[1024] = {0};
        \\    int node;
        \\    int len;
        \\    const char *compatible;
        \\    const fdt32_t *value;
        \\    const fdt32_t expected = cpu_to_fdt32(42);
        \\
        \\    if (fdt_create_empty_tree(blob, sizeof(blob)) != 0)
        \\        return 1;
        \\    if (fdt_setprop_string(blob, 0, "compatible",
        \\                           "zig,libfdt-smoke-test") != 0)
        \\        return 2;
        \\
        \\    node = fdt_add_subnode(blob, 0, "test@0");
        \\    if (node < 0)
        \\        return 3;
        \\    if (fdt_setprop(blob, node, "value", &expected,
        \\                    sizeof(expected)) != 0)
        \\        return 4;
        \\
        \\    compatible = fdt_getprop(blob, 0, "compatible", &len);
        \\    if (compatible == NULL ||
        \\        len != sizeof("zig,libfdt-smoke-test") ||
        \\        strcmp(compatible, "zig,libfdt-smoke-test") != 0)
        \\        return 5;
        \\
        \\    value = fdt_getprop(blob, node, "value", &len);
        \\    if (value == NULL || len != sizeof(*value) ||
        \\        fdt32_to_cpu(*value) != 42)
        \\        return 6;
        \\
        \\    if (fdt_pack(blob) != 0)
        \\        return 7;
        \\    if (fdt_check_full(blob, fdt_totalsize(blob)) != 0)
        \\        return 8;
        \\
        \\    return 0;
        \\}
        \\
    );

    const smoke_module = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    smoke_module.addCSourceFile(.{
        .file = smoke_source,
        .flags = &.{"-std=gnu11"},
    });

    const smoke_test = b.addExecutable(.{
        .name = "libfdt-smoke-test",
        .root_module = smoke_module,
    });
    smoke_module.linkLibrary(libfdt);

    const run_smoke_test = b.addRunArtifact(smoke_test);
    const test_step = b.step("test", "Run the libfdt smoke test");
    test_step.dependOn(&run_smoke_test.step);
}
