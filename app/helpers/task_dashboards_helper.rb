module TaskDashboardsHelper

  def task_dashboards_links(task, tag_type="span", url_base="transaction")
    #if message_detail.is_task && message_detail.actionable?(current_user)
      out = safe_empty_string
      if url_base == INBOX
        url = "remote_task_update_path"
        url_option = INBOX
      elsif url_base == 'Sent'
        url = "remote_task_update_path"
        url_option = 'Sent'
      elsif url_base == 'assigned'
        url = "remote_task_update_path"
        url_option = 'assigned'
      else
        url = "task_path"
        url_option = nil
      end
      if task.status != Ct::Task::CLOSED
        if task.status == Ct::Task::OPEN
          out << link_to("Start", remote_task_update_path(id: task.id, state: 'in_progress', type: url_option), method: "post") if permitted_to?(:start_task,:tasks) && can_start_or_execute_task(task)
          #if url_base == INBOX
          out << facebox_link_to("Assign",
                      url: assign_tasks_path(:id => task.id, :task_type_id => task.task_type_id, :group_id => task.group_id, :type => url_option),
                      method: :get) if permitted_to?(:assign_task,:tasks) && task.operator_id.blank?
        end
        if task.status == Ct::Task::IN_PROGRESS || task.status == Ct::Task::ASSIGNED || task.status == Ct::Task::OPEN
            if task.task_type.category_code.name == "Approval" || task.task_type.category_code.name == "Revision"
              if task.trackable_type == "MarketVehicleAuth"
               mva = task.trackable
               out << facebox_link_to("Approve or Reject", url: approve_form_market_vehicle_auths_path(:id=> mva&.id, url_base: url_base, task_id: task.id), method: :get) if permitted_to?(:execute_task,:tasks) && can_start_or_execute_task(task) && has_privilege?(:can_approve_market_vehicle)
              else
              out << facebox_link_to("Approve",
                          url: edit_note_path(:state => 'approved',:id => task.id, :type => url_option),
                          method: :get) if permitted_to?(:execute_task,:tasks) && can_start_or_execute_task(task)
              out << facebox_link_to("Reject",
                        url: edit_note_path(:state => 'rejected',:id => task.id, :type => url_option),
                        method: :get) if permitted_to?(:execute_task,:tasks) && can_start_or_execute_task(task)
              end
            elsif task.task_type.category_code.name == "Tracking" || task.task_type.category_code.name == "Execution"
              out << facebox_link_to("Complete",
                    url: edit_note_path(:state => 'completed',:id => task.id, :type => url_option),
                    method: :get) if permitted_to?(:execute_task,:tasks) && can_start_or_execute_task(task)
            end
        end
    end
    out
  end
  
  def show_approvers(task, url_option)
     facebox_link_to(image_tag('assign_user.png', alt: "Approvers", title: "Approvers", class: "tipsy_tag small_image"),
            url: approval_users_path(:id => task.id, :task_type_id => task.task_type_id, :group_id => task.group_id, :type => url_option),
            method: :get) if (url_option == 'Sent' || url_option == INBOX) && task.status != Ct::Task::ASSIGNED
  end

  def can_start_or_execute_task(task)
    current_user.task_assignments.map(&:task_type_id).include?(task.task_type.id) &&
      (current_user.id == task.operator_id ||
       task.location_id.blank? ||
       current_user.subscribed_facility_ids.include?(task.location_id))
  end

  def can_recreate_approval_task?(task)
     task&.task_rule.present? && task&.execution_status == "rejected" && task&.reapproval_task_id.blank?
  end

  def pending_revision_tasks_dashboards_links(task, tag_type="span", url_base="transaction")
    #if message_detail.is_task && message_detail.actionable?(current_user)
      out = safe_empty_string      
        out << facebox_link_to("Approve",
                          url: edit_note_path(:state => 'approved',:id => task.id),
                          method: :get) if permitted_to?(:execute_task,:tasks)
        out << facebox_link_to("Reject",
                        url: edit_note_path(:state => 'rejected',:id => task.id),
                        method: :get) if permitted_to?(:execute_task,:tasks)
      out
  end

  def dynamic_display_name(task)
    case task.trackable_type
    when "Company"
      link_to task.dynamic_display_reference, (task.trackable_class_name == "Shipper" ? "/partners/#{task.trackable_id}/edit?partner=customer" : "/partners/#{task.trackable_id}/edit?partner=vendor")
    when "Contract"
      if current_company_id == task.trackable&.customer_id
        link_to task.dynamic_display_reference, "/contracts/#{task.trackable_id}/edit_rates?type=vendor"
      else
      link_to task.dynamic_display_reference, "/contracts/#{task.trackable_id}/edit_rates?type=customer"
      end
    when "RevisionRequestHeader"
      if task.trackable.entityable.response_id.blank?
        if task.trackable.entityable.is_a?(SuppServiceOrderBill)
          link_to task.dynamic_display_reference, service_order_path(task.trackable.entityable.supplementary_service_order&.id)
        elsif task.trackable.entityable.number.blank?
          link_to task.dynamic_display_reference, "/manifests/#{task.trackable.entityable.manifest.try(:id)}"
        else
          link_to task.dynamic_display_reference, "/consignments/#{task.trackable.entityable_id}?tab=index"
        end
      else        
        link_to task.dynamic_display_reference, "/procurements/#{task.trackable.entityable.response_id}/challans/#{task.trackable.entityable_id}"
      end  
    when "TransportOrder"
      if task.trackable.is_a?(Challan)
       document = task.trackable
       link_to task.dynamic_display_reference, procurement_challan_path(document.response, document)
      else
      link_to task.dynamic_display_reference, "/consignments/#{task.trackable_id}?tab=index"
      end
    when "User"
      task.reference
    when "VehicleAvailability"
      link_to task.dynamic_display_reference,  vehicle_availability_path(task.trackable), :method => :get
    when "SubscribedVehicle" 
      link_to task.dynamic_display_reference,  vehicle_path(task.trackable.vehicle), :method => :get
    when "MarketVehicleAuth"
      if task.trackable.present?
        request  = task&.trackable&.request
        requestable = request.requestable
        path = requestable.is_a?(Manifest) ? manifest_path(requestable&.id) : requestable.is_a?(Request) ?  pickup_request_path(requestable&.id) : ""
        link_to task.dynamic_display_reference, path
      end
    when "Request"
      if task.trackable.is_booked
        link_to task.request_reference_number, pickup_request_path(task.trackable)
      else
        link_to task.request_reference_number, quote_path(task.trackable)
      end
    when "SupplementaryServiceOrder"
      link_to task.dynamic_display_reference, service_order_path(task.trackable) if task.trackable.present?
    when "Invoice"
      invoice_type = task.trackable.vendor_id == current_company_id ? CUSTOMER : VENDOR
      link_to task.dynamic_display_reference, invoice_path(task.trackable, :type => invoice_type)
    when "Manifest"
      link_to task.dynamic_display_reference, manifest_path(task.trackable)
    when "Pod"
      link_to task.dynamic_display_reference, "/consignments/#{task.trackable&.lr_id}"
    else
      task.trackable.name
    end
      
  end

  def display_assign_task_name(task)
    case task.trackable_type
    when "RevisionRequestHeader"
      if task.trackable.entityable.number.blank?
        number = task.trackable.entityable.manifest.number
      else
        number = task.trackable.entityable.number
      end
      (task.trackable_entityable_class_name + " : " + number)
    when "TransportOrder"
      (task.trackable_class_name + " : " + task.trackable.number)
    when "User"
      task.reference
    when "VehicleAvailability"
      if task.vehicle_check_in_approval_task_type.vehicle_check_type_id == 4 
         "Vehicle check-Out approval for #{task.trackable.vehicle_number}"
      else
         "Vehicle check-in approval for #{task.trackable.vehicle_number}"
      end
    when "MarketVehicleAuth"
      task.trackable.request.requestable_type  if task.trackable.present?
    when "Request"
      reference_number(task.trackable)
    when "SupplementaryServiceOrder"
      (task.trackable_class_name + " : " + task.trackable.number)
    when "Invoice"
      (task.trackable_class_name + " : " + task.trackable.shipx_reference.to_s)
    when "Manifest"
      (task.trackable_class_name + " : " + task.trackable.number.to_s)
    when "Pod"
      (task.trackable_class_name + " : " + task.trackable&.lr&.number)
    else
      (task.trackable_type + " : " + (task.trackable&.name.presence || task.trackable_id).to_s)
    end
  end

  def display_revision_requested_for_name(task)
    case task.trackable_type
    when "RevisionRequestHeader"
      ("Requested For: "+task.trackable.requested_for_type + "#" + task.trackable.requested_for.number) if task.trackable&.requested_for.present?
    end
  end

end
