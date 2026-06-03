platform :ios, '16.0'

use_frameworks!

target 'svgapreView' do
  pod 'SVGAPlayer'
end

post_install do |installer|
  installer.generated_projects.each do |project|
    project.targets.each do |target|
      target.build_configurations.each do |config|
        config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
      end
    end
    project.save
  end

  pbobjc_file = File.join(__dir__, 'Pods', 'SVGAPlayer', 'Source', 'pbobjc', 'Svga.pbobjc.m')
  next unless File.exist?(pbobjc_file)

  content = File.read(pbobjc_file)
  import_line = '#import <libkern/OSAtomicDeprecated.h>'
  next if content.include?(import_line)

  patched_content = content.sub('#import "Svga.pbobjc.h"', "#{import_line}\n#import \"Svga.pbobjc.h\"")
  File.write(pbobjc_file, patched_content)
end
