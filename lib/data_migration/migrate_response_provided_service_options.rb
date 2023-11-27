#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "updating provided service option on existing responses"

Response.all.each do |res|
  if res.read_attribute(:provided_service_option_id).nil?
    service = res.request.service
    res.provided_service_option_id = res.service_provider.default_provided_service_option_for(service, res.request.service_option).try(:id) if service.present?
    res.save!
  end
end

