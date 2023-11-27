#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
require 'logger'

Rails.env ||= ActiveSupport::StringInquirer.new('development')

logger = Logger.new(MAILER_LOG)

quotes = []
ActiveRecord::Base.transaction do
  quotes = Quote.where(:new_response_entered_flag =>  true)
  Quote.update_all "new_response_entered_flag = false", "new_response_entered_flag = true"
end

quotes.each do |quote|
  logger.info "Delivering email to #{quote.shipper_contact_emails} for quote # #{quote.id} at #{Time.current}"
  QuoteMailer.delay.summary_to_shipper(quote, quote.shipper_contact_emails, quote.quote_creator)
end

