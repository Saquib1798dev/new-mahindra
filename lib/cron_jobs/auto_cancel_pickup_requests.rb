#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "Auto Cancel Pickup Requests --- START ----"
puts "Start time: #{Time.current}"

    company_id = (ARGV[0]).to_i
    return if company_id.blank?

    puts "Rails env is #{Rails.env}, Auto cancel pickup requests for company_id= #{company_id}"

    sla = ActivitySla.where(company_id: company_id).where('next_activity1 like ?', '%Pickup request cancellation%')&.last
    target_days = sla&.next_activity1_target_days
    return if target_days.blank?

    target_date = Date.current - target_days.days
    puts "Rails env is #{Rails.env}, Auto cancel pickup requests older than #{TranstechHelper.notify_date_without_time(target_date)} for company_id= #{company_id}"

    pickup_requests = Quote.joins(:quote_service_provider_responses).where('requests.status <> "CANCELED"').where('requests.status <> "CLOSED"').where('ready_for_pickup_at < ?', target_date).where(requestable_id: nil, is_booked: true, system_request_type: "CONSIGNMENT").where('responses.service_provider_id = ?',  company_id).where('responses.is_booked = ?', true)
    pickup_requests = pickup_requests&.select{ |pr| pr.can_cancel? }
    pickup_request_ids = pickup_requests&.map(&:id)
    return if pickup_request_ids.blank?

    quote_params = {"reason_for_closing_text"=>"Auto canceled pickup requests", "status"=>"CANCELED"}

    pickup_request_ids.each_slice(250).map do |batch|
      bprs = Quote.where(id: batch).all
      bprs.map do |quote|
        if SidekiqWorker.is_worker_active?(CancelQuoteWorker)
          Rails.logger.info("Sidekiq active - queuing CancelQuoteWorker")
          CancelQuoteWorker.perform_async(quote.id, quote_params)
        else
          Rails.logger.info("Sidekiq inactive - using Delayed Job for quote cancel")
          quote.send_later(:cancel, quote_params)
        end     
      end
    end

puts "End time: #{Time.current}"
puts "Auto Cancel Pickup Requests --- END ---- size = #{pickup_request_ids.size}"
puts "**************************"
