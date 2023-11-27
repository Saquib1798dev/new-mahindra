#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
Rails.env ||= ActiveSupport::StringInquirer.new('test')

Company.all.each do |company|
  puts "generating invoices for #{company.name}"
  company.generate_all_customer_invoices if company.is_a?(ServiceProvider) && company.generate_customer_invoices
  company.generate_all_self_billing_invoices if company.generate_self_billing_invoices
end
