class RevisionRequestHeader < ActiveRecord::Base
	include ExtendedProperties

	belongs_to :entityable, polymorphic: true
	belongs_to :requested_for, polymorphic: true
	has_many   :revision_request_details
	has_many   :events,                     :as => :eventable,   :dependent => :destroy
  	has_many   :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy
  	extend_properties_with :revision_request_header_extended_properties, default: {auto_approve_or_reject: 'manual approval'}, participants: Proc.new{|_rh| _rh.entityable.try(:participants) }
    
	def self.create_revision_detail(params,obj, create_revision_event=true, current_user=nil, requested_for_id=nil, requested_for_type=nil, validate_total_charge=true)
		transaction do
			if params[:type] == "Charge" && validate_total_charge
	            revision_total_charge = total_charge_of_revision_details(params[:revision_details])
		        raise ShipxException.new("Total charge cannot be negative", self) if (obj.total_charge.to_f + revision_total_charge) < 0.0
			end

			  _revision_type = params[:type] == "Weight" ? Event::WEIGHT_REVISION : Event::CHARGE_REVISION
				revision = obj.revision_request_headers.create!(requested_for_id: requested_for_id, requested_for_type: requested_for_type, revision_type: _revision_type)
				if params["revision"].nil?
				   revision_details = params[:revision_details]
				else
				revision_details = params[:revision_check].map{|v|
					params["revision"][v].to_h.delete_if{|k,v| v.blank?}
				}
			  end
				revision.revision_request_details.create!(revision_details)
				#event_master_record_id = EventMasterRecord.find_or_create_by_entity_type_and_name_and_sequence_number(obj.class.name, Event::REVISION, 10).try(:id)
				event_master_record_id = EventMasterRecord.find_or_create_by(entity_type: obj.class.name, name: Event::REVISION, sequence_number: 10).try(:id)
				obj.events.create!(event_type: Event::REVISION,
	                            event_master_record_id: event_master_record_id,
	                            occurred_at: Time.current,
	                            description: "#{obj.class.name} #{obj.number} - #{params[:type]} #{Event::REVISION}") if create_revision_event

				#_event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(revision.class.name, _revision_type).try(:id)
				_event_master_record_id = EventMasterRecord.find_by(entity_type: revision.class.name, name: _revision_type).try(:id)
				event = revision.events.create!(event_type: _revision_type,
	                            event_master_record_id: _event_master_record_id,
	                            event_location_facility_id: current_user&.facility_id,
	                            occurred_at: Time.current)

				company_id             = obj&.shipx_customer&.id
                                customer_id, vendor_id = event.company_ids_from_eventable(obj)

				group = Ct::Group.find_best_match(company_id,customer_id, vendor_id)
			        raise ShipxException.new("No valid task group found", self) unless group.present?

			        raise ShipxException.new("No task rule exists to create revision.", self) unless event.eligible_task_rules.present?

				revision
		 end
	end

	def update_all_details(params,obj)
		transaction do
			notes = (params.has_key?(:ct_task) ? params[:ct_task][:notes] : "")
			reason_code = (params.has_key?(:ct_task) && params[:ct_task][:closing_reason_code_id].present? ?  CategoryCode.find_by_id(params[:ct_task][:closing_reason_code_id]).try(:name) : "")
			event_type = ((params.has_key?(:state) && params[:state] == "rejected") ? Event::REJECTED : Event::APPROVED)
			event_master_record_id = EventMasterRecord.find_or_create_by(entity_type: self.entityable.class.name, name: event_type, sequence_number: 10).try(:id)
			self.entityable.events.create!(event_type: event_type,
                                event_master_record_id: event_master_record_id,
	                            occurred_at: Time.current,
	                            description: "#{self.entityable.class.name} #{self.entityable.number} #{notes} #{reason_code}- #{event_type}")
			if params[:state] != "rejected"
				update_obj = {}
				edited_status = false
                edited_status = true if params.key?(:edit) && params[:edit][:detail] == "true"				
        if self.revision_type_id == 1  || self.revision_type == Event::WEIGHT_REVISION
					self.revision_request_details.each do |v|
						requested_value = v.requested_value
						if edited_status
							requested_value = params[:data][v.id.to_s][:requested_value]
							v.update_attributes(requested_value:requested_value)
						end
						update_obj[v.field_name] = requested_value
						update_obj["original_volume"] = v.current_value if v.field_name == "volume"
						update_obj["original_weight"] = v.current_value if v.field_name == "weight"
						update_obj["weight_measure"]  = v.requested_unit_measure if v.requested_unit_measure.present?
					end
					self.entityable.set_volume_updated_manually_flag(true) if update_obj["volume"].present? && update_obj["original_volume"] != update_obj["volume"]
					self.entityable.update_attributes!(update_obj)
				elsif self.revision_type_id == 2 || self.revision_type == Event::CHARGE_REVISION
					get_all_chargers = self.entityable.return_or_build_charge_line_items
					update_obj["charge_line_items_attributes"] = {}
					record_hash = {}
					get_all_chargers.each_with_index{|item,i| 
						record_hash[i.to_s]={
							"description" => item.description,
			                "sequence_number" => item.sequence_number,
			                "estimated_units" => item.estimated_units,
			                "units" => item.units,
			                "unit_charge" => item.unit_charge,
			                "unit_measure" => item.unit_measure,
			                "fixed_charge" => item.fixed_charge,
			                "is_minimum_charge" => item.is_minimum_charge,
			                "total_charge" => item.total_charge,
			                "notes" => "",
			                "rating_rule_id" => item.rating_rule_id,
            				"id" => item.id
		            }}
          record_hash.select!{|key, val| self.revision_request_details.map(&:field_id).include?(val["id"].to_s)}
					self.revision_request_details.each do |v|
						record = record_hash.find{|key,val| val["id"].to_s == v.field_id}
						if record.present?
                            edited_status = false
							edited_status = true if params[:data].present? && params[:data][v.id.to_s].present? && params[:data][v.id.to_s].key?("requested_value") 
							requested_value = v.requested_value
							requested_unit = v.requested_unit
							if edited_status
								requested_value = params[:data][v.id.to_s][:requested_value] 
								v.update_attributes(requested_value:requested_value.to_f)
							end
              temp_new_total = (requested_value.to_f * requested_unit.to_f)
              temp_new_total = temp_new_total / 100.0 if RatingRule.percentage_unit_types.include?(record_hash[record.first]["unit_measure"]) 
              temp_new_total += record_hash[record.first]["fixed_charge"].to_f
							rating_rule    = RatingRule.find_by_id(record_hash[record.first]["rating_rule_id"])
              rating_rule_minimum_charge = temp_new_total.to_f < rating_rule.try(:min_charges).to_f ? rating_rule.try(:min_charges).to_f : nil
              temp_total = rating_rule_minimum_charge.presence || temp_new_total
              temp_total = rating_rule.try(:max_charges).to_f > 0.0 && temp_total.to_f > rating_rule.try(:max_charges).to_f ? rating_rule.try(:max_charges).to_f : temp_total
							
							record_hash[record.first]["units" ] = (requested_unit.blank? ? record.last["units"] : requested_unit)
					    record_hash[record.first]["unit_charge"]= requested_value.to_f 
			        record_hash[record.first]["total_charge"] = temp_total
              record_hash[record.first]["is_minimum_charge"] = rating_rule_minimum_charge.present?
					    record_hash[record.first]["notes"] = v.notes
						end
					end
					update_obj["charge_line_items_attributes"] = record_hash
					self.entityable.update_charges(update_obj) if update_obj["charge_line_items_attributes"].present?
					sos = self.entityable.supplementary_service_orders if self.entityable.respond_to?(:supplementary_service_orders)
					if sos.present?
						sos.each do |so|
							#sidekiq
							if so.customer_supplementary_service_order_bill.present?
								customer_bill = so.customer_supplementary_service_order_bill
								if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
								  ComputeRateAndSaveWorker.perform_in(30.seconds,customer_bill&.class.name, customer_bill&.id)
								else
								  so.customer_supplementary_service_order_bill&.send_later(:compute_rate_and_save) 
								end
							end
							if so.vendor_supplementary_service_order_bill.present?
                vendor_order_bill = so.vendor_supplementary_service_order_bill
                if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
                  ComputeRateAndSaveWorker.perform_in(30.seconds,vendor_order_bill.class.name, vendor_order_bill.id)
                else
                  so.vendor_supplementary_service_order_bill&.send_later(:compute_rate_and_save) 
                end
							end
						end
					end
				end
			end
			self.update_attributes!(active:false,approver_notes:notes)
		end
	end

	def update_revision_detail(params)
	   transaction do
	    notes = (params.has_key?(:ct_task) ? params[:ct_task][:notes] : "")
       self.revision_request_details.each do |v|
          next unless params[:data].present? && params[:data][v.id.to_s].present? && params[:data][v.id.to_s].key?("requested_value")
          requested_value = params[:data][v.id.to_s][:requested_value]
          v.update_attributes(requested_value:requested_value.to_f)
        end
       self.update_attributes!(approver_notes:notes)
	  end
	end


	def self.create_contract_revision_detail(params,obj,revision_task_type)
		return false unless obj.is_a?(Contract)
		transaction do
			revision = obj.revision_request_headers.create!(revision_type_id:params[:type_id], requester_notes: params[:requester_notes])
			revision.revision_request_details.create!(params[:revision_details])

			_event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(revision.class.name, Event::CONTRACT_CHARGE_REVISION).try(:id)
			event = revision.events.create!(event_type: Event::CONTRACT_CHARGE_REVISION,
	                           event_master_record_id: _event_master_record_id,
	                           occurred_at: Time.current)

			group = Ct::Group.find_best_match(obj.shipx_customer_id, obj.customer_id, obj.vendor_id)
			raise ShipxException.new("No valid task group found", self) unless group.present?

			raise ShipxException.new("No task rule exists to create revision.", self) unless event.eligible_task_rules.present?

			return true
		end
	end

  def self.update_revisons!(current_user, type, type_id, revisionable, changed_revision_dtl_hash)
    self.transaction do
      changed_field_ids = changed_revision_dtl_hash&.keys
      raise ShipxException.new("No revisions selected", self) unless changed_field_ids.present?

      if type == "Charge"
        revision_total_charge = total_charge_of_revision_details(changed_revision_dtl_hash.values)
        raise ShipxException.new("Total charge cannot be negative", self) if (revisionable.total_charge.to_f + revision_total_charge) < 0.0
      end

      # Modify existing revisions if any
      _revision_type = type == "Weight" ? Event::WEIGHT_REVISION : Event::CHARGE_REVISION
  		current_revision_hdrs = revisionable.revision_request_headers.
                                 where(active: true).where("revision_type_id = ? OR revision_type = ?", type_id, _revision_type).
                                 preload(:revision_request_details).
                                 all
      revision_dtls_to_be_modified = current_revision_hdrs.map(&:revision_request_details).flatten.select { |rrd| changed_field_ids.include?(rrd.field_id) }
      revision_dtls_to_be_modified.map { |rrd| rrd.update_attributes!(requested_value: changed_revision_dtl_hash[rrd.field_id][:requested_value]) }
  
  
      # Create new revisions if reqd
      revision_dtls_to_be_created = changed_revision_dtl_hash.reject { |k, v| revision_dtls_to_be_modified.map(&:field_id).include?(k) }
      if revision_dtls_to_be_created.present?
        params = { type: type, type_id: type_id, revision_details: revision_dtls_to_be_created.values }
        new_revision = RevisionRequestHeader.create_revision_detail(params, revisionable, true, current_user, nil, nil, false)
      end
  
      # get all changed revision headers
      revision_hdrs = revision_dtls_to_be_modified.map(&:revision_request_header).flatten.compact.uniq
      revision_hdrs << new_revision if new_revision.present?
  
      # auto approve/reject revision hdrs and prepare return message
      status_hash = auto_approve_or_reject_revision_headers(revision_hdrs, current_user)
      display_messgae_for_update_revisions(status_hash)
    end
  end

  def self.auto_approve_or_reject_revision_headers(revision_hdrs, current_user)
    return_hash = {"approved" => [], "rejected" => [], "sent for approval" => []}
    revision_hdrs.each do |rrh|
      task = rrh.ct_tasks.last
      case rrh.auto_approve_or_reject.to_s.downcase
      when "approve"
        task&.update_task( {state: "approved", ct_task: {notes: "Auto Approved"} }, current_user) unless task.blank? || task.closed?
        return_hash["approved"] << rrh
      when "reject"
				task&.update_task( {state: "rejected", ct_task: {notes: "Auto Rejected"} }, current_user) unless task.blank? || task.closed?
        return_hash["rejected"] << rrh
      else
        return_hash["sent for approval"] << rrh
      end
    end
    return_hash.select { |k, v| v.size > 0 }
  end

  def self.display_messgae_for_update_revisions(status_hash)
    case status_hash.size
    when 1 then "The revision request will be #{status_hash.keys.first}"
    when 2 then "Revision requests are partially #{status_hash.keys.join(" and ")}"
    when 3 then "Revision requests are partially approved, rejected and sent for approval"
    else "Revision request is updated"
    end
  end

  def self.total_charge_of_revision_details(params)
    return 0 if params.blank?
    revision_total_charge = 0
    params.each do |v|
        total_charge = 0
        v['requested_value'] = 0 if v['requested_value'].blank?
        v['requested_unit']       = v['requested_unit'].to_f.ceil if v['current_unit_measure'] == RatingRule::DETENTION_CHARGE
        if v['current_unit_measure'] == RatingRule::ABSOLUTE
          v['requested_unit'] = 1 if v['requested_unit'].blank? || v['requested_unit'].to_f > 0
          total_charge += v['requested_value'].to_f
        elsif RatingRule.percentage_unit_types.include?(v['current_unit_measure'])
          v['requested_unit'] = 0 if v['requested_unit'].blank?
          total_charge += v['requested_value'].to_f * v['requested_unit'].to_f / 100.0
        else
          v['requested_unit'] = 0 if v['requested_unit'].blank?
          total_charge += v['requested_value'].to_f * v['requested_unit'].to_f
        end
        revision_total_charge += ChargeHelperMethods.is_penalty?(v[:field_name]) ? -1 * total_charge : total_charge
    end
    revision_total_charge
  end

  def shipx_customer
    @shipx_customer ||= entityable.shipx_customer if entityable.respond_to?(:shipx_customer)
  end

  def get_facility_for_task(facility_type = nil, company = nil)
    return unless facility_type.present?

    return entityable.get_facility_for_task(facility_type, company) if entityable.respond_to?(:get_facility_for_task)
  end

end

# == Schema Information
#
# Table name: revision_request_headers
#
#  id                 :integer          not null, primary key
#  entityable_id      :integer
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime
#  updated_at         :datetime
#  entityable_type    :string(25)
#  revision_type_id   :integer
#  active             :boolean          default(TRUE)
#  approver_notes     :string(255)
#  requester_notes    :string(255)
#  requested_for_id   :integer
#  requested_for_type :string(25)
#  revision_type      :string(255)
#
