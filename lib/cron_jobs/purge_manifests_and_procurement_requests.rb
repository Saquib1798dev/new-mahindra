#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "purging manifests.."
puts "started at #{Time.current}"
seven_days = 7.days.ago
manifests = Manifest.where("updated_at < ?", seven_days).
                     where("NOT EXISTS (select '1' from manifest_lrs where manifest_id = manifests.id)").
                     includes(:procurement_request)

puts "manifest ids are [#{manifests.map(&:id).join(', ')}]"

manifests.each do |manifest|
  if manifest.procurement_request.present?
    manifest.procurement_request.destroy
  end
  manifest.destroy
end

puts "finished purging manifests"
puts "ended at #{Time.current}"
puts "**************************"
