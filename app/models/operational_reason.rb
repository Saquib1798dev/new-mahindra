class OperationalReason < ActiveRecord::Base
	belongs_to :event
	belongs_to :operationable, :polymorphic => true

	has_many                    :analytics_jobs,            as: :entity, :dependent => :destroy
	after_save                  :trigger_analytics_job
	after_destroy               :create_delete_analytics_job


	def trigger_analytics_job
		return unless Rails.application.config.analytics_enabled && needs_analytics_trigger?
		analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: 'OperationalReason')
		@analytics_job_triggered = true
	end

	def needs_analytics_trigger?
		Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?) &&  [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities)].flatten.compact.include?("OperationalReason")
	end

	def create_delete_analytics_job
		return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?) && [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities_for_delete)].flatten.compact.include?("OperationalReason")
		AnalyticsJob.create(entity_id:self.id, entity_type: self.class.name, shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'OperationalReason')
	end

	def shipx_customer
		event&.shipx_customer
	end

	def shipx_customer_id
		shipx_customer&.id
	end

	def shipx_customer_name
		shipx_customer&.name
	end
	
	def description
		event&.description
	end

	def event_creator_name
		event&.creator&.name
	end

	def event_creator_email
		event&.creator&.email
	end

	def event_occurred_at
		event&.occurred_at
	end

	def event_created_at
		event&.created_at
	end

	def event_location
		event&.location
	end

	def event_reported_by
		event&.reported_by.presence || event_creator_name
	end
	
	def event_lat
		event&.lat
	end
	
	def event_lng
		event&.lng
	end

	def event_type
	  event.event_type
	end

	def operationable_number
		operationable.number if operationable.respond_to?(:number)
	end

end

# == Schema Information
#
# Table name: operational_reasons
#
#  id                 :integer          not null, primary key
#  event_id           :integer
#  operationable_type :string(255)
#  operationable_id   :integer
#  reason_code_id     :integer
#  reason_code        :string(255)
#  occurred_at        :datetime
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
# Indexes
#
#  index_operational_reasons_on_event_id          (event_id)
#  index_operational_reasons_on_operationable_id  (operationable_id)
#
