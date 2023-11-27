module Shipx
  class Application 
    REVISION = File.exists?(File.join(Rails.root, 'REVISION')) ? File.open(File.join(Rails.root, 'REVISION'), 'r') { |f| f.gets.try(:chomp).to_s.first(7) } : `git log --pretty=format:"%h" -n1`
    VERSION = File.exists?(File.join(Rails.root, 'VERSION')) ? File.open(File.join(Rails.root, 'VERSION'), 'r') { |f| f.gets.try(:chomp) } : "4.0.x"
  end
end
