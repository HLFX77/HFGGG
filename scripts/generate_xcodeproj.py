#!/usr/bin/env python3
"""Generate a clean, deterministic Xcode project (HLFxMasters.xcodeproj) and xcscheme."""

from __future__ import annotations

import hashlib
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
PROJ_DIR = ROOT / "HLFxMasters.xcodeproj"
SCHEME_DIR = PROJ_DIR / "xcshareddata" / "xcschemes"


def uid(seed: str) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:24].upper()


def file_type_for(path: pathlib.Path) -> str:
    suf = path.suffix.lower()
    return {
        ".swift": "sourcecode.swift",
        ".plist": "text.plist.xml",
        ".entitlements": "text.plist.entitlements",
        ".xcassets": "folder.assetcatalog",
        ".obj": "text",
        ".png": "image.png",
        ".wav": "audio.wav",
        ".md": "net.daringfireball.markdown",
        ".yml": "text",
    }.get(suf, "file")


def main() -> None:
    PROJ_DIR.mkdir(parents=True, exist_ok=True)
    SCHEME_DIR.mkdir(parents=True, exist_ok=True)

    app_sources = sorted(
        list((ROOT / "Sources" / "Core").rglob("*.swift"))
        + list((ROOT / "Sources" / "App").rglob("*.swift"))
    )
    test_sources = sorted((ROOT / "Tests" / "HLFxMastersTests").rglob("*.swift"))
    model_files = sorted((ROOT / "Resources" / "Models").glob("*.obj"))
    texture_files = sorted((ROOT / "Resources" / "Textures").glob("*.png"))
    audio_files = sorted((ROOT / "Resources" / "Audio").glob("*.wav"))

    assets_cat = ROOT / "Sources" / "App" / "Assets.xcassets"
    info_plist = ROOT / "Sources" / "App" / "Info.plist"
    entitlements = ROOT / "Sources" / "App" / "HLFxMasters.entitlements"
    export_plist = ROOT / "ExportOptions.plist"
    project_yml = ROOT / "project.yml"
    readme = ROOT / "README.md"

    all_resource_files = [assets_cat] + model_files + texture_files + audio_files
    extra_non_build_files = [info_plist, entitlements, export_plist, project_yml, readme]

    # Identifiers
    project_id = uid("project:HLFxMasters")
    proj_cfg_list_id = uid("cfglist:project")
    proj_dbg_id = uid("cfg:project:Debug")
    proj_rel_id = uid("cfg:project:Release")

    app_target_id = uid("target:HLFxMasters")
    app_cfg_list_id = uid("cfglist:HLFxMasters")
    app_dbg_id = uid("cfg:HLFxMasters:Debug")
    app_rel_id = uid("cfg:HLFxMasters:Release")
    app_product_id = uid("product:HLFxMasters.app")
    app_sources_phase_id = uid("phase:app:sources")
    app_fw_phase_id = uid("phase:app:frameworks")
    app_res_phase_id = uid("phase:app:resources")

    test_target_id = uid("target:HLFxMastersTests")
    test_cfg_list_id = uid("cfglist:HLFxMastersTests")
    test_dbg_id = uid("cfg:HLFxMastersTests:Debug")
    test_rel_id = uid("cfg:HLFxMastersTests:Release")
    test_product_id = uid("product:HLFxMastersTests.xctest")
    test_sources_phase_id = uid("phase:test:sources")
    test_fw_phase_id = uid("phase:test:frameworks")
    test_res_phase_id = uid("phase:test:resources")
    test_dep_id = uid("dep:test->app")
    test_proxy_id = uid("proxy:test->app")

    # Groups
    main_group_id = uid("group:root")
    products_group_id = uid("group:Products")
    sources_group_id = uid("group:Sources")
    core_group_id = uid("group:Sources/Core")
    app_group_id = uid("group:Sources/App")
    resources_group_id = uid("group:Resources")
    models_group_id = uid("group:Resources/Models")
    textures_group_id = uid("group:Resources/Textures")
    audio_group_id = uid("group:Resources/Audio")
    tests_group_id = uid("group:Tests")
    tests_sub_group_id = uid("group:Tests/HLFxMastersTests")

    def rel(p: pathlib.Path) -> str:
        return p.relative_to(ROOT).as_posix()

    file_refs: list[str] = []
    build_files: list[str] = []

    ref_id_map: dict[pathlib.Path, str] = {}
    for p in app_sources + test_sources + all_resource_files + extra_non_build_files:
        rpath = rel(p)
        fid = uid(f"fileref:{rpath}")
        ref_id_map[p] = fid
        ft = file_type_for(p)
        file_refs.append(
            f'\t\t{fid} /* {p.name} */ = {{isa = PBXFileReference; lastKnownFileType = {ft}; name = "{p.name}"; path = "{rpath}"; sourceTree = "<group>"; }};'
        )

    app_source_build_ids: list[str] = []
    for p in app_sources:
        bid = uid(f"build:app:src:{rel(p)}")
        app_source_build_ids.append(bid)
        build_files.append(
            f'\t\t{bid} /* {p.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {ref_id_map[p]} /* {p.name} */; }};'
        )

    app_res_build_ids: list[str] = []
    for p in all_resource_files:
        bid = uid(f"build:app:res:{rel(p)}")
        app_res_build_ids.append(bid)
        build_files.append(
            f'\t\t{bid} /* {p.name} in Resources */ = {{isa = PBXBuildFile; fileRef = {ref_id_map[p]} /* {p.name} */; }};'
        )

    test_source_build_ids: list[str] = []
    for p in test_sources:
        bid = uid(f"build:test:src:{rel(p)}")
        test_source_build_ids.append(bid)
        build_files.append(
            f'\t\t{bid} /* {p.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {ref_id_map[p]} /* {p.name} */; }};'
        )

    # Product references
    file_refs.append(
        f'\t\t{app_product_id} /* HLFxMasters.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = HLFxMasters.app; sourceTree = BUILT_PRODUCTS_DIR; }};'
    )
    file_refs.append(
        f'\t\t{test_product_id} /* HLFxMastersTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = HLFxMastersTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};'
    )

    core_files = [p for p in app_sources if "Sources/Core/" in rel(p)]
    app_swift_files = [p for p in app_sources if "Sources/App/" in rel(p)]

    def child_lines(paths: list[pathlib.Path]) -> str:
        return "\n".join(f"\t\t\t\t{ref_id_map[p]} /* {p.name} */," for p in paths)

    pbxproj = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

/* Begin PBXBuildFile section */
{chr(10).join(build_files)}
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
\t\t{test_proxy_id} /* PBXContainerItemProxy */ = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {project_id} /* Project object */;
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {app_target_id};
\t\t\tremoteInfo = HLFxMasters;
\t\t}};
/* End PBXContainerItemProxy section */

/* Begin PBXFileReference section */
{chr(10).join(file_refs)}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{app_fw_phase_id} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{test_fw_phase_id} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{main_group_id} /* HLFxMasters */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{ref_id_map[project_yml]} /* project.yml */,
\t\t\t\t{ref_id_map[export_plist]} /* ExportOptions.plist */,
\t\t\t\t{ref_id_map[readme]} /* README.md */,
\t\t\t\t{sources_group_id} /* Sources */,
\t\t\t\t{resources_group_id} /* Resources */,
\t\t\t\t{tests_group_id} /* Tests */,
\t\t\t\t{products_group_id} /* Products */,
\t\t\t);
\t\t\tname = "HLFxMasters";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{products_group_id} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{app_product_id} /* HLFxMasters.app */,
\t\t\t\t{test_product_id} /* HLFxMastersTests.xctest */,
\t\t\t);
\t\t\tname = "Products";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{sources_group_id} /* Sources */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{core_group_id} /* Core */,
\t\t\t\t{app_group_id} /* App */,
\t\t\t);
\t\t\tname = "Sources";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{core_group_id} /* Core */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{child_lines(core_files)}
\t\t\t);
\t\t\tname = "Core";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{app_group_id} /* App */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{child_lines(app_swift_files + [assets_cat, info_plist, entitlements])}
\t\t\t);
\t\t\tname = "App";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{resources_group_id} /* Resources */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{models_group_id} /* Models */,
\t\t\t\t{textures_group_id} /* Textures */,
\t\t\t\t{audio_group_id} /* Audio */,
\t\t\t);
\t\t\tname = "Resources";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{models_group_id} /* Models */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{child_lines(model_files)}
\t\t\t);
\t\t\tname = "Models";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{textures_group_id} /* Textures */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{child_lines(texture_files)}
\t\t\t);
\t\t\tname = "Textures";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{audio_group_id} /* Audio */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{child_lines(audio_files)}
\t\t\t);
\t\t\tname = "Audio";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{tests_group_id} /* Tests */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{tests_sub_group_id} /* HLFxMastersTests */,
\t\t\t);
\t\t\tname = "Tests";
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{tests_sub_group_id} /* HLFxMastersTests */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{child_lines(test_sources)}
\t\t\t);
\t\t\tname = "HLFxMastersTests";
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{app_target_id} /* HLFxMasters */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {app_cfg_list_id} /* Build configuration list for PBXNativeTarget "HLFxMasters" */;
\t\t\tbuildPhases = (
\t\t\t\t{app_sources_phase_id} /* Sources */,
\t\t\t\t{app_fw_phase_id} /* Frameworks */,
\t\t\t\t{app_res_phase_id} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = HLFxMasters;
\t\t\tproductName = HLFxMasters;
\t\t\tproductReference = {app_product_id} /* HLFxMasters.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
\t\t{test_target_id} /* HLFxMastersTests */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {test_cfg_list_id} /* Build configuration list for PBXNativeTarget "HLFxMastersTests" */;
\t\t\tbuildPhases = (
\t\t\t\t{test_sources_phase_id} /* Sources */,
\t\t\t\t{test_fw_phase_id} /* Frameworks */,
\t\t\t\t{test_res_phase_id} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{test_dep_id} /* PBXTargetDependency */,
\t\t\t);
\t\t\tname = HLFxMastersTests;
\t\t\tproductName = HLFxMastersTests;
\t\t\tproductReference = {test_product_id} /* HLFxMastersTests.xctest */;
\t\t\tproductType = "com.apple.product-type.bundle.unit-test";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{project_id} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1540;
\t\t\t\tLastUpgradeCheck = 1540;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{app_target_id} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.4;
\t\t\t\t\t}};
\t\t\t\t\t{test_target_id} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.4;
\t\t\t\t\t\tTestTargetID = {app_target_id};
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {proj_cfg_list_id} /* Build configuration list for PBXProject "HLFxMasters" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = fr;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\tfr,
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {main_group_id};
\t\t\tproductRefGroup = {products_group_id} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{app_target_id} /* HLFxMasters */,
\t\t\t\t{test_target_id} /* HLFxMastersTests */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{app_res_phase_id} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{chr(10).join(f"\t\t\t\t{bid}," for bid in app_res_build_ids)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{test_res_phase_id} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{app_sources_phase_id} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{chr(10).join(f"\t\t\t\t{bid}," for bid in app_source_build_ids)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{test_sources_phase_id} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{chr(10).join(f"\t\t\t\t{bid}," for bid in test_source_build_ids)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
\t\t{test_dep_id} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {app_target_id} /* HLFxMasters */;
\t\t\ttargetProxy = {test_proxy_id} /* PBXContainerItemProxy */;
\t\t}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
\t\t{proj_dbg_id} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tENABLE_USER_SCRIPT_SANDBOXING = NO;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tMARKETING_VERSION = 1.0.0;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t\tSWIFT_VERSION = 5.9;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{proj_rel_id} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tDEAD_CODE_STRIPPING = YES;
\t\t\t\tENABLE_BITCODE = NO;
\t\t\t\tENABLE_USER_SCRIPT_SANDBOXING = NO;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tMARKETING_VERSION = 1.0.0;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";
\t\t\t\tSWIFT_VERSION = 5.9;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{app_dbg_id} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = Sources/App/HLFxMasters.entitlements;
\t\t\t\tCODE_SIGN_IDENTITY = "Apple Development";
\t\t\t\tINFOPLIST_FILE = Sources/App/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.hlfx.masters;
\t\t\t\tPRODUCT_NAME = HLFxMasters;
\t\t\t\tSUPPORTS_MACCATALYST = NO;
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{app_rel_id} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = Sources/App/HLFxMasters.entitlements;
\t\t\t\tCODE_SIGN_IDENTITY = "Apple Development";
\t\t\t\tINFOPLIST_FILE = Sources/App/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.hlfx.masters;
\t\t\t\tPRODUCT_NAME = HLFxMasters;
\t\t\t\tSUPPORTS_MACCATALYST = NO;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{test_dbg_id} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tBUNDLE_LOADER = "$(TEST_HOST)";
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t\t"@loader_path/Frameworks",
\t\t\t\t);
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.hlfx.masters.tests;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tTEST_HOST = "$(BUILT_PRODUCTS_DIR)/HLFxMasters.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/HLFxMasters";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{test_rel_id} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tBUNDLE_LOADER = "$(TEST_HOST)";
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t\t"@loader_path/Frameworks",
\t\t\t\t);
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.hlfx.masters.tests;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tTEST_HOST = "$(BUILT_PRODUCTS_DIR)/HLFxMasters.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/HLFxMasters";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{proj_cfg_list_id} /* Build configuration list for PBXProject "HLFxMasters" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{proj_dbg_id} /* Debug */,
\t\t\t\t{proj_rel_id} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{app_cfg_list_id} /* Build configuration list for PBXNativeTarget "HLFxMasters" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{app_dbg_id} /* Debug */,
\t\t\t\t{app_rel_id} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{test_cfg_list_id} /* Build configuration list for PBXNativeTarget "HLFxMastersTests" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{test_dbg_id} /* Debug */,
\t\t\t\t{test_rel_id} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */
\t}};
\trootObject = {project_id} /* Project object */;
}}
"""
    (PROJ_DIR / "project.pbxproj").write_text(pbxproj, encoding="utf-8")

    xcscheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1540"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{app_target_id}"
               BuildableName = "HLFxMasters.app"
               BlueprintName = "HLFxMasters"
               ReferencedContainer = "container:HLFxMasters.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "NO"
            buildForProfiling = "NO"
            buildForArchiving = "NO"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{test_target_id}"
               BuildableName = "HLFxMastersTests.xctest"
               BlueprintName = "HLFxMastersTests"
               ReferencedContainer = "container:HLFxMasters.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{test_target_id}"
               BuildableName = "HLFxMastersTests.xctest"
               BlueprintName = "HLFxMastersTests"
               ReferencedContainer = "container:HLFxMasters.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target_id}"
            BuildableName = "HLFxMasters.app"
            BlueprintName = "HLFxMasters"
            ReferencedContainer = "container:HLFxMasters.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target_id}"
            BuildableName = "HLFxMasters.app"
            BlueprintName = "HLFxMasters"
            ReferencedContainer = "container:HLFxMasters.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
    (SCHEME_DIR / "HLFxMasters.xcscheme").write_text(xcscheme, encoding="utf-8")
    print("HLFxMasters.xcodeproj et HLFxMasters.xcscheme generes avec succes.")


if __name__ == "__main__":
    main()
