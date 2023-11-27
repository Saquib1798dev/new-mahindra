class MigrateProcurementRequestResponsesToQuotes < ActiveRecord::Migration
  def self.up
      Request.transaction do
        ProcurementRequest.all.map do |pr|
          pr.type = 'Quote'
          pr.status = 'PROCESSED' if pr.status.blank?
          pr.number_of_trucks_required = 1
          pr.save!
          q = Quote.find_by_id(pr.id)
          if q.all_transport_orders_delivered_or_canceled? && q.requestable_is_closed_or_canceled?
            Request.transaction do 
              q.update_attributes!(:status => Request::CLOSED)
              Response.update_all({:status => Response::CLOSED}, {:request_id => q.id})
            end
          end
        end

        ProcurementResponse.all.map do |pr|
          pr.update_attribute(:type, 'QuoteServiceProviderResponse')
        end
      end

  end

  def self.down
  end
end
