#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "canceling inactive manifests.."
puts "started at #{Time.current}"
service_provider_id = (ARGV[0]).to_i
number_of_days = (ARGV[1].presence || 7).to_i
puts "service_provider_id #{service_provider_id}, number_of_days #{number_of_days}"
return if number_of_days < 1
manifest_ids = Manifest.where(status: Manifest::ACTIVE).
                     where("updated_at < ?", number_of_days.days.ago).
                     where(service_provider_id: service_provider_id).
                     where("NOT EXISTS (select '1' from manifest_lrs where manifest_id = manifests.id)").
                     pluck(:id)

puts "manifest ids are [#{manifest_ids.join(', ')}]"
manifest_ids.each_slice(100) do |_ids|
  manifests = Manifest.where(id: _ids).all
  manifests.each do |manifest|
    next unless manifest.cancelable?
    manifest.cancel!
  end
end
puts "finished canceling inactive manifests"
puts "ended at #{Time.current}"
puts "**************************"