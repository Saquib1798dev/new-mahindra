module CommonTaskEventCreation
	extend ActiveSupport::Concern
	included do
		after_create :generate_task_event
	end

	protected

	def generate_task_event
		event_type = Event::CREATED
		event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(self.class.base_class.name, event_type).try(:id)
		return if event_master_record_id.blank?
		self.events.create!(event_type: event_type,
	                        event_master_record_id: event_master_record_id,
	                        occurred_at: Time.current,
	                        creator_id: self.creator_id,
													updater_id: self.creator_id,
	                        description: "#{self.class.base_class.name} - #{self.name} #{event_type}") if self.class.base_class.name != "SubscribedVehicle"
		entity_type = fetch_entity_type
		unless entity_type.blank?
			parent_company_id = User.find_by_id(creator_id).try(:employed_by) if creator_id.present? && !self.is_a?(SubscribedVehicle)
			parent_company_id = self.company_id if self.is_a?(SubscribedVehicle)
			default_holds = DefaultHold.fetch_default_hold_details(parent_company_id,entity_type) if parent_company_id.present?
			if default_holds.present?
			    hold = {:hold_type => {},:type => entity_type, :current_user_id => creator_id}
				default_holds.each { |e| 
		            hold[:hold_type][e.hold_type_id] = {
		                                                :remarks => "Default hold", 
		                                                :date_and_time => Time.current.strftime('%d-%b-%Y %I:%M %p')
		                                              }
		        }
	            hold[:hold_type][:ids] = default_holds.map(&:hold_type_id)
	        	Hold.create_hold_details(self,hold)
			end
		end
	end

	def fetch_entity_type
		entity_type = nil
		if self.is_a?(Shipper)
			entity_type = "Customer"
		elsif self.is_a?(ServiceProvider)
			entity_type = "Vendor"
		elsif self.is_a?(Contract)
			entity_type = "Contract"
		elsif self.is_a?(SubscribedVehicle)
			entity_type = "Vehicle"
		end
		entity_type
	end

end