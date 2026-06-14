#!/usr/bin/env ruby
# Adds the iOS Share Extension target + App Group entitlement to the Flutter project.
# Idempotent — running twice does not produce duplicates.
#
# Usage:  cd ios && ruby scripts/add_share_extension.rb

require 'xcodeproj'

PROJECT_PATH = File.expand_path('../Runner.xcodeproj', __dir__)
PROJECT      = Xcodeproj::Project.open(PROJECT_PATH)

MAIN_TARGET_NAME = 'Runner'
EXT_TARGET_NAME  = 'ShareExtension'
EXT_GROUP_NAME   = 'ShareExtension'
EXT_FOLDER_NAME  = 'ShareExtension'
APP_GROUP        = 'group.dev.sangwook.promptWallet.ios'

# --- Main target ---
main_target = PROJECT.targets.find { |t| t.name == MAIN_TARGET_NAME }
abort("Cannot find Runner target") unless main_target

MAIN_BUNDLE_ID = main_target.build_configurations.first
                            .build_settings['PRODUCT_BUNDLE_IDENTIFIER']
puts "Main bundle id: #{MAIN_BUNDLE_ID}"

# --- Share Extension target (create if missing) ---
ext_target = PROJECT.targets.find { |t| t.name == EXT_TARGET_NAME }
if ext_target
  puts "ShareExtension target already exists — updating settings only."
else
  puts "Creating ShareExtension target..."
  ext_target = PROJECT.new(Xcodeproj::Project::Object::PBXNativeTarget)
  ext_target.name = EXT_TARGET_NAME
  ext_target.product_name = EXT_TARGET_NAME
  ext_target.product_type = 'com.apple.product-type.app-extension'
  ext_target.build_configuration_list =
    Xcodeproj::Project::ProjectHelper.configuration_list(PROJECT, :ios, '13.0', :ios)

  product_ref = PROJECT.products_group.new_reference("#{EXT_TARGET_NAME}.appex")
  product_ref.include_in_index = '0'
  product_ref.set_explicit_file_type
  ext_target.product_reference = product_ref

  PROJECT.targets << ext_target
end

# --- Build settings on both Debug/Release ---
ext_target.build_configurations.each do |bc|
  s = bc.build_settings
  s['PRODUCT_NAME']                       = EXT_TARGET_NAME
  s['PRODUCT_BUNDLE_IDENTIFIER']          = "#{MAIN_BUNDLE_ID}.#{EXT_TARGET_NAME}"
  s['INFOPLIST_FILE']                     = "#{EXT_FOLDER_NAME}/Info.plist"
  s['CODE_SIGN_ENTITLEMENTS']             = "#{EXT_FOLDER_NAME}/#{EXT_TARGET_NAME}.entitlements"
  s['IPHONEOS_DEPLOYMENT_TARGET']         = '14.0'
  s['SWIFT_VERSION']                      = '5.0'
  s['SKIP_INSTALL']                       = 'YES'
  s['CLANG_ENABLE_MODULES']               = 'YES'
  s['ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES'] = 'NO'
  s['DEFINES_MODULE']                     = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS']            = '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  s['MTL_ENABLE_DEBUG_INFO']              = (bc.name == 'Debug' ? 'INCLUDE_SOURCE' : 'NO')
  s['SWIFT_OPTIMIZATION_LEVEL']           = (bc.name == 'Debug' ? '-Onone' : '-O')
  s['CODE_SIGN_STYLE']                    = 'Automatic'
  s['MARKETING_VERSION']                  = '1.0.0'
  s['CURRENT_PROJECT_VERSION']            = '1'
  s['SUPPORTED_PLATFORMS']                = 'iphoneos iphonesimulator'
  s['SDKROOT']                            = 'iphoneos'
  s['TARGETED_DEVICE_FAMILY']             = '1,2'
  s['ARCHS']                              = '$(ARCHS_STANDARD)'

  # Inherit dev team from main if present
  dev_team = main_target.build_configurations
                        .find { |b| b.name == bc.name }
                        &.build_settings&.dig('DEVELOPMENT_TEAM')
  s['DEVELOPMENT_TEAM'] = dev_team if dev_team
end

# --- File references in the project nav ---
ext_group = PROJECT.main_group[EXT_GROUP_NAME] ||
            PROJECT.main_group.new_group(EXT_GROUP_NAME, EXT_FOLDER_NAME)

def find_or_add(group, basename)
  existing = group.files.find { |f| f.path == basename || f.display_name == basename }
  existing || group.new_reference(basename)
end

swift_ref = find_or_add(ext_group, 'ShareViewController.swift')
plist_ref = find_or_add(ext_group, 'Info.plist')
ent_ref   = find_or_add(ext_group, 'ShareExtension.entitlements')

# Mark Info.plist and entitlements correctly (no compilation)
plist_ref.last_known_file_type = 'text.plist.xml'
ent_ref.last_known_file_type   = 'text.plist.entitlements'

# --- Build phases (sources, resources, framework links) ---
sources_phase = ext_target.source_build_phase
sources_phase.clear if sources_phase.files_references.empty? == false &&
                       ENV['PROMPT_WALLET_CLEAR_SOURCES'] == '1'

unless sources_phase.files_references.include?(swift_ref)
  sources_phase.add_file_reference(swift_ref)
end

frameworks_phase = ext_target.frameworks_build_phase
# Nothing to add manually — implicit UIKit linkage via UIKit framework search paths is handled by Xcode
# But to be safe, add UIKit:
unless ext_target.frameworks_build_phase.files_references.any? { |f| f.path&.include?('UIKit.framework') }
  uikit = PROJECT.frameworks_group['iOS']&.files&.find { |f| f.name == 'UIKit.framework' } ||
          PROJECT.frameworks_group.new_reference('System/Library/Frameworks/UIKit.framework')
  uikit.source_tree = 'SDKROOT' if uikit.source_tree != 'SDKROOT'
  frameworks_phase.add_file_reference(uikit) rescue nil
end

# --- Embed Extension into main app ---
embed_phase_name = 'Embed App Extensions'
embed_phase = main_target.copy_files_build_phases.find { |p| p.name == embed_phase_name }
unless embed_phase
  embed_phase = main_target.new_copy_files_build_phase(embed_phase_name)
  embed_phase.dst_subfolder_spec = '13' # PlugIns
end

product_ref = ext_target.product_reference
unless embed_phase.files_references.include?(product_ref)
  build_file = embed_phase.add_file_reference(product_ref)
  build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
end

# Embed App Extensions는 Thin Binary script보다 *이전에* 위치해야 cycle을 피한다.
# Xcode 15+ fused phases가 Thin Binary 입력으로 Runner.app 전체 디렉터리 트리를 잡고,
# 그 트리에 PlugIns/ShareExtension.appex가 포함되어 있어야 하기 때문.
main_target.build_phases.delete(embed_phase)
thin_idx = main_target.build_phases.index do |phase|
  phase.respond_to?(:name) && phase.name == 'Thin Binary'
end
if thin_idx
  main_target.build_phases.insert(thin_idx, embed_phase)
else
  main_target.build_phases << embed_phase
end

# --- Make Runner depend on ShareExtension so it builds first ---
unless main_target.dependencies.any? { |d| d.target == ext_target }
  main_target.add_dependency(ext_target)
end

# --- Runner build settings: Xcode 15+ sandbox / linker gen 비활성화 (cycle 회피) ---
# 더불어 simulator 빌드가 가능하도록 SUPPORTED_PLATFORMS 명시.
main_target.build_configurations.each do |bc|
  bc.build_settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO'
  bc.build_settings['LM_ENABLE_LINK_GENERATION'] = 'NO'
  bc.build_settings['SUPPORTED_PLATFORMS'] = 'iphoneos iphonesimulator'
end

# Project-level configurations (target settings 보다 상위)에도 명시
PROJECT.build_configurations.each do |bc|
  bc.build_settings['SUPPORTED_PLATFORMS'] = 'iphoneos iphonesimulator'
end

# --- Main app entitlements wiring ---
main_target.build_configurations.each do |bc|
  bc.build_settings['CODE_SIGN_ENTITLEMENTS'] ||= 'Runner/Runner.entitlements'
end
runner_group = PROJECT.main_group['Runner']
unless runner_group.files.any? { |f| f.display_name == 'Runner.entitlements' }
  runner_group.new_reference('Runner.entitlements')
end

PROJECT.save
puts "Done. Open Xcode and the new target/group should be visible."
