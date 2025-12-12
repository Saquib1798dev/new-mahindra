class Hold < ActiveRecord::Base
	belongs_to :hold_type
	belongs_to :entityable, polymorphic: true
	scope :fetch_holds,->(hold_type_ids,entityable_id,entityable_type) {where("hold_type_id in (#{hold_type_ids.join(',')}) and entityable_id = ? and entityable_type = ?", entityable_id,entityable_type)}


	#adding or removing holds depend on params unlock.
	def self.hold_status_updation(params)
		transaction do
			parent_object = params[:parent_type].classify.constantize.find(params[:type_id])
			if params[:unlock] == "true"
				self.remove_hold_details(parent_object,params,parent_object.is_a?(Facility) ? false : true)
			else
				self.create_hold_details(parent_object,params,parent_object.is_a?(Facility) ? false : true)
			end
		end	
	end

	def self.remove_hold_details(parent_object,params,update_task=true,delete_hold=true)
		params[:hold_type][:ids] ||= []
		missing_ids = params[:hold].select{|k,v| params[:hold_type][:ids].map(&:to_s).include?(k.to_s)}
		unless missing_ids.blank?
			self.where("id in (#{missing_ids.values.join(',')})").delete_all if delete_hold
			event_type = ((params.has_key?(:state) && params[:state] == "rejected") ? Event::REJECTED : Event::RELEASED_FROM_HOLD)
			event_master_record_id = EventMasterRecord.where(entity_type: parent_object.class.name, name: event_type).first.try(:id)
			missing_ids.each do |key,value|
	          parent_object.events.create!(creator_id: params[:current_user_id],
	          					event_type: event_type,
                                event_master_record_id: event_master_record_id,
	                            occurred_at: Time.zone.parse(params[:hold_type][key][:date_and_time]),
	                            event_location_facility_id: parent_object.is_a?(TransportOrder) ? parent_object.current_location_facility_id : nil,
	                            description: [HoldType.release_event_description(key), params[:hold_type][key][:remarks], "" ].reject(&:blank?).join(' - '))                 	  
	      	  parent_object.save!
	        end
	        self.update_tasks(parent_object,params,missing_ids) if update_task
    	end
	end

	def self.update_tasks(parent_object,params,missing_ids)
		if missing_ids.present?
			tasks = parent_object.ct_tasks.where("status != ? and hold_type_id in (?)",Ct::Task::CLOSED,missing_ids.keys.join(','))
			tasks.each do |task|
				task.close!(nil, nil, params[:hold_type][task.hold_type_id.to_s][:remarks], params[:state])
			end if tasks.present?
		end
	end

	def self.create_hold_details(parent_object,params,create_ct_task=true)
		params[:hold_type][:ids].each do |hold|
			_entity_type = case parent_object.class.name
				             when "Quote" then params[:parent_type].humanize
				             when "SupplementaryServiceOrder" then params[:type] #no need to humanize
				             else
			               params[:type].humanize
				             end
		  event_master_record_id = EventMasterRecord.where(entity_type: _entity_type, name: Event::HOLD).first.try(:id)
		  hold_obj = parent_object.holds.create!(hold_type_id:hold,remarks:params[:hold_type][hold][:remarks])
          parent_object.events.create!(creator_id: params[:current_user_id],
                            event_type: Event::HOLD,
                            event_master_record_id: event_master_record_id,
                            occurred_at: Time.zone.parse(params[:hold_type][hold][:date_and_time]),
                            event_location_facility_id: parent_object.is_a?(TransportOrder) ? parent_object.current_location_facility_id : nil,
                            description: [HoldType.hold_event_description(hold), params[:hold_type][hold][:remarks], "" ].reject(&:blank?).join(' - '))
		  self.create_ct_tasks(parent_object,hold_obj,params) if create_ct_task
      	  parent_object.save! 
        end
	end

	#generating new task
	def self.create_ct_tasks(obj,hold_obj,params)
		#fetching task type using hold type
		company_id = User.find(params[:current_user_id]).employed_by if !obj.is_a?(SubscribedVehicle)
		company_id = obj.company if obj.is_a?(SubscribedVehicle)
		creator = company_id.primary_user if obj.is_a?(SubscribedVehicle) && User.find(params[:current_user_id]).employed_by != company_id
		hold_task_types = hold_obj.hold_type&.hold_type_task_types&.select{|ht| ht.task_type&.company == company_id && ht.task_type&.active == true}
		hold_task_types.each do |hold_task_type|
		    group = Ct::Group.find_best_match1(company_id, obj.id)
		    if group.present?
		    tasks_obj = obj.ct_tasks.create!({task_type_id: hold_task_type.task_type_id,
			                      task_priority: hold_task_type.task_type.task_priority,
			                      group_id: group.id,
			                      status: Ct::Task::OPEN,
			                      start_no_earlier_than: Time.current,
			                      notes: "",
			                      hold_type_id: hold_task_type.hold_type_id })
		    	if creator.present? && obj.is_a?(SubscribedVehicle)
		    		tasks_obj.creator = creator 
		    		tasks_obj.save!
		    	end
			end
		end if hold_task_types.present?
	end

	def self.create_new_tasks(params)
		transaction do
			params[:hold_type][:ids] ||= []
			hold_ids = params[:hold].select{|k,v| params[:hold_type][:ids].include?(k)}
			hold_ids.each do |key,value|
				hold = find(value)
				self.create_ct_tasks(hold.entityable,hold,params)
			end unless hold_ids.blank?
		end
	end

	#get All events
	def self.all_events(parent_object,user, from_time=nil, to_time=nil,event_count=nil)
		evnts = parent_object.events
		evnts = evnts.select { |e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time) } if from_time.present? || to_time.present?
		#evnts = evnts.select{ |e| user.subscribed_event_type?(e.entity_type, e.event_type) } if user.present?
	  #evnts = evnts.sort_by(&:occurred_at)
	  evnts = evnts.last(event_count) if event_count.present? && evnts.count >= event_count
		evnts
	end

	def self.manage_hold_details(curr_hold, attrs, new_task_rule, entityable, tasks_type, current_user)
		_hold_type_id = entityable.is_a?(Lr) && curr_hold.present? ? curr_hold.hold_type_id(curr_hold.hold_type, entityable.shipx_customer_id) : curr_hold&.hold_type_id
	  if new_task_rule.blank? || new_task_rule&.auto_hold_type_id != _hold_type_id
	    Hold.remove_hold_if_required(curr_hold, attrs, entityable, tasks_type, current_user) if curr_hold.present?
	    Hold.fetch_or_create_hold_for(new_task_rule, entityable, current_user) if new_task_rule&.auto_hold_type_id.present? && ["approved", "completed"].include?(attrs[:state].downcase)
	  elsif new_task_rule.present? && new_task_rule.auto_hold_type_id == _hold_type_id
	    return curr_hold
	  end
	end

	def self.remove_hold_if_required(curr_hold, attrs, entityable, tasks_type, current_user)
	  return unless entityable.ct_tasks.where(status: Ct::Task::OPEN, hold_id: curr_hold.id).blank?

	  can_delete_hold, event_type, description_type = (attrs[:state] == "rejected" && tasks_type == "Approval") ? [false, Event::REJECTED, "not removed"] : [true, Event::RELEASED_FROM_HOLD, "removed"]
	  event_master_record_id = EventMasterRecord.where(entity_type: entityable.class.name, name: event_type).first.try(:id)
	  description            = entityable.class.name == "Lr" ? [ConsignmentHold.release_event_description(curr_hold&.hold_type, description_type), attrs[:ct_task][:notes], "" ].reject(&:blank?).join(' - ') : [HoldType.release_event_description(curr_hold&.hold_type_id, description_type), attrs[:ct_task][:notes], "" ].reject(&:blank?).join(' - ')

	  entityable.events.create!(creator_id: current_user&.id,
	                          event_type: event_type,
	                          event_master_record_id: event_master_record_id,
	                          occurred_at: Time.current,
	                          event_location_facility_id: entityable.is_a?(TransportOrder) ? entityable.current_location_facility_id : nil,
	                          description: description)

	  curr_hold.destroy if can_delete_hold
	end

  def self.fetch_or_create_hold_for(selected_rule, entityable, current_user)
    hold = entityable.class.name == 'Lr' ? entityable.consignment_holds.where(hold_type: selected_rule.hold_type).last : entityable.holds.where(hold_type_id: selected_rule&.auto_hold_type_id).last
    hold = put_entityable_on_hold(selected_rule, entityable, current_user) if hold.blank?
    hold
  end

   def self.put_entityable_on_hold(selected_rule, entityable, current_user)
     _entity_type = case entityable.class.name
          when "ServiceProvider" then "Vendor"
          when "Shipper" then "Customer"
          else entityable.class.name
          end
    event_master_record_id = EventMasterRecord.where(entity_type: _entity_type, name: Event::HOLD).first.try(:id)
    hold         = entityable.class.name == 'Lr' ? entityable.consignment_holds.create!(hold_type: selected_rule.hold_type) : entityable.holds.create!(hold_type_id: selected_rule&.auto_hold_type_id)
    _description = ConsignmentHold.hold_event_description(selected_rule&.hold_type)
    entityable.events.create!(creator_id: current_user&.id,
                          event_type: Event::HOLD,
                          event_master_record_id: event_master_record_id,
                          occurred_at: Time.current,
                          event_location_facility_id: entityable.is_a?(TransportOrder) ? entityable.current_location_facility_id : nil,
                          description: _description)
    hold
  end

def self.selected_hold_in_use?(attrs)
	attrs[:hold_type][:ids] ||= []
	ids = attrs[:hold].select{|k,v| attrs[:hold_type][:ids].map(&:to_s).include?(k.to_s)}
	return false unless ids.present?
	parent_object = attrs[:parent_type].classify.constantize.find(attrs[:type_id])
	# holds = self.where("id in (#{ids.values.join(',')})")
	valid_ids = ids.values.map(&:to_i)
	holds = self.where(id: valid_ids)
	return false unless parent_object.present? && parent_object.respond_to?(:ct_tasks)
	parent_object.ct_tasks.where(hold_id: holds.map(&:id)).where(status: Ct::Task::OPEN).present?
end

end

# == Schema Information
#
# Table name: holds
#
#  id              :integer          not null, primary key
#  hold_type_id    :integer
#  entityable_id   :integer
#  entityable_type :string(255)
#  remarks         :string(255)
#  reason_code_id  :integer
#  creator_id      :integer
#  updater_id      :integer
#  created_at      :datetime
#  updated_at      :datetime
#
