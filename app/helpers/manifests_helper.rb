# == Schema Information
#
# Table name: manifests
#
#  id                             :integer          not null, primary key
#  number                         :string(25)
#  vehicle_number                 :string(15)
#  string                         :string(15)
#  origin_facility_id             :integer
#  final_destination_facility_id  :integer
#  service_provider_id            :integer
#  status                         :string(15)
#  creator_id                     :integer
#  updater_id                     :integer
#  created_at                     :datetime
#  updated_at                     :datetime
#  is_delivery_to_customer        :boolean          default(FALSE)
#  truck_category_id              :integer
#  trip_distance                  :integer
#  demo_is_vhc_generated          :boolean          default(FALSE)
#  destination_vendor_facility_id :integer
#  destination_vendor_id          :integer
#  lane_id                        :integer
#  manifest_date                  :datetime
#  service_option_id              :integer
#  delivery_user_id               :integer
#  trip_order_id                  :integer
#  last_event_at                  :datetime
#  last_event_type                :string(255)
#  last_event_description         :string(255)
#  first_dispatch_date            :datetime
#  from_challan_id                :integer
#  reference_number               :string(255)
#  notes                          :string(255)
#
# Indexes
#
#  idx_manifests_on_sp_status_lane_id                 (service_provider_id,status,lane_id)
#  index_manifests_on_service_provider_id_and_number  (service_provider_id,number)
#

module ManifestsHelper
  def customer_delivery_icon
    image_tag('home.png', :alt => 'delivery to customer', :title => 'delivery to customer location', :class => 'tipsy_tag') if @manifest.is_delivery_to_customer == true
  end

  def manifest_procurement_link(manifest)
    if has_privilege?(:procure_against_manifest) || has_privilege?(:create_challan_against_trip)
      String.new.tap do |out|
        _requestable = manifest.find_requestable_of_transloading
        trip_id = manifest.id if _requestable.is_a?(Quote)
        if manifest.can_procure? && !manifest.procurement_request_booked? && !manifest.draft_consignments?
          out << link_to(image_tag('ba_assignment.png', :alt => 'BA Assignment', :title => 'BA Assignment', :class => 'tipsy_tag'), new_ba_add_procurement_path(_requestable&.procurement_request&.id, :requestable_type => _requestable.class.name, :requestable_id => _requestable&.id)) if _requestable&.procurement_request&.id
          if has_privilege?(:create_challan_against_trip) &&  !manifest.spot_authorization_required? && (current_user.can_create_trip?(manifest.lane) || can_procure_transloading_trip(manifest))
            out << link_to(image_tag('create_challan_now.png', :alt => 'Create Challan', :title => 'Create Challan Now', :class => 'tipsy_tag'),
                                                                            new_challan_now_path(requestable_params(_requestable).merge({:trip_id => trip_id})))

            # out << link_to(image_tag('ba_assignment.png', :alt => 'BA Assignment', :title => 'BA Assignment', :class => 'tipsy_tag'), new_ba_add_procurement_path(_requestable&.procurement_request&.id, :requestable_type => _requestable.class.name, :requestable_id => _requestable&.id)) if _requestable&.procurement_request&.id
            # TODO: Add privilege for this below condition.
            # if _requestable.procurement_request.present?
            #   out << link_to(image_tag('ba_assignment.png', :alt => 'BA Assignment', :title => 'BA Assignment', :class => 'tipsy_tag'),
            #                                                                 new_ba_add_procurement_path(_requestable.procurement_request&.id, :requestable_type => _requestable.class.name, :requestable_id => _requestable&.id))
            # end
          elsif manifest.spot_authorization_required? && !can_procure_transloading_trip(manifest) && !@manifest.draft_consignments?
            out << facebox_link_to(image_tag('create_challan_now.png', :alt => 'Create Challan', :title => 'Create Challan Now', :class => 'tipsy_tag'), 
                                                        :url => new_market_vehicle_auth_path(manifest_id: manifest.id), :method => :get)

          end
          if has_privilege?(:procure_against_manifest) && (current_user.can_create_trip?(manifest.lane) && manifest.parent_trip_id.nil?)
            out << link_to(image_tag('procure.png', :alt => 'Procure', :title => 'Procure', :class => 'tipsy_tag'), 
                                                                          procurements_path(requestable_params(manifest)),{:class=>'hide_link'})
            out << ajax_loader_image
          end
        elsif manifest.challan && manifest.procurement_response
          out << link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'See LR/VHC Generated', :class => 'tipsy_tag'), 
                                                                            procurement_challan_path(manifest.procurement_response, manifest.challan))
        elsif (manifest.procurement_response  && current_user.can_create_trip?(manifest.lane)) && !manifest.spot_authorization_required? 
          out << link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'Generate LR/VHC', :class => 'tipsy_tag'), 
                                                                            new_procurement_challan_path(manifest.procurement_response))
        elsif manifest.spot_authorization_required? && current_user.can_create_trip?(manifest.lane) && manifest.procurement_request.present? && manifest.booked_procurement_response.present? && manifest.try(&:procurement_request).try(&:market_vehicle_auths).try(&:last).try(&:can_create_challan)
          out << link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'Generate LR/VHC', :class => 'tipsy_tag'), 
                                                                            new_procurement_challan_path(manifest.booked_procurement_response))
 

        end
  
        if permitted_to?(:service_provider_reassignment, :manifests) && manifest.can_reassign_procurement? && !manifest.dispatched? && !manifest.is_confirmed? && !manifest.challan.try(:payment_recorded?) && current_user.can_create_trip?(manifest.lane)
          out << facebox_link_to(image_tag('reassign.png', :alt => 'Reject', :title => 'Reject booking', :class => 'tipsy_tag'), 
                                                        :url => reject_booked_response_quote_path(manifest.procurement_request), :method => :get)
        end
      end.html_safe #Safe
    end
  end

  def confirm_or_unconfirm_before_dispatch_link(manifest)
    return unless has_privilege?(:confirm_manifest_before_dispatch)
    String.new.tap do |out|
      if @manifest.can_be_confirm?
        out << link_to(image_tag('circle_check.png', :alt => 'Confirm', :title => 'Confirm to Dispatch', :class => 'tipsy_tag'), confirm_before_dispatch_manifest_path(@manifest), {:class=>'hide_link'})
        out << ajax_loader_image
      elsif @manifest.is_confirmed? && (@manifest.first_dispatch_date.blank? || !@manifest.dispatched?)
        out << link_to(image_tag('circle_cross.png', :alt => 'Unconfirm', :title => 'Un-Confirm to Dispatch', :class => 'tipsy_tag'), un_confirm_before_dispatch_manifest_path(@manifest), {:class=>'hide_link'})
        out << ajax_loader_image
      end
    end.html_safe #Safe
  end

  def dispatch_event_status(manifest, dispatch_event)
    if manifest.closed?
      "Closed"
    else
      dispatch_event.present? && dispatch_event.try(:event_location_facility).present? ? "Dispatched from #{dispatch_event.event_location_facility.try(:full_name)} on #{formatted_date(dispatch_event.occurred_at, true)}"  : dispatch_event.present? ?  "Dispatched on #{formatted_date(dispatch_event.occurred_at, true)}" : manifest.status.titleize
    end
  end

  def procurement_request_service_provider(manifest)
   if manifest.present? && manifest.procurement_request.present?
     booked_response = manifest.procurement_request.booked_response
     if booked_response.present?
       if booked_response.service_provider_id == current_company_id
       else
         booked_response.service_provider.try(:name)
       end
     end
   end
  end

  def transport_order_vehicle_number(manifest)
   if manifest.present? && manifest.procurement_request.present?
     transport_order = manifest.procurement_request.transport_order
     if transport_order.present?
       transport_order.pickup_vehicle_number
     end
   end
  end

  def annotate_manifest_if_required(manifest)
    if manifest.annotate?
      image_tag("Clock.png", :alt => 'priority',  :title  => 'priority', :class => 'tipsy_tag')
    end
  end

  def annotate_lr_if_required(lr)
    if lr.current_eta.present? && lr.current_eta.to_date <= Date.current
      image_tag("Clock.png", :alt => 'priority',  :title  => formatted_date2(lr.current_eta.to_date) , :class => 'tipsy_tag')
    elsif lr.current_eta.present? && lr.original_eta.present? && lr.current_eta > lr.original_eta 
      image_tag("Clock.png", :alt => 'priority',  :title  => formatted_date2(lr.current_eta.to_date) , :class => 'tipsy_tag')
    end
  end

  def manifest_lr_status_with_link(manifest, lr,type)
    status = lr.display_status_for_manifest(manifest)
    unless [ManifestLr::STATUS_ADDED, ManifestLr::STATUS_BEING_LOADED].include?(status)
      if type=='status'
        if lr.manifest_lrs.find_by_manifest_id(manifest.id).present?
          link_to status.titleize, packages_manifest_path(manifest, lr: lr)
        else
          status.titleize
        end
      elsif type == 'action' && can_force_unload_lr_from_trip?(manifest, lr, status)
        if manifest.manifest_deps_packages.present? || (manifest.deps_incidents.present? && manifest.is_scan_complete == false)
          link_to image_tag('force.png', :title => 'DEPS Pending for Verification!', :class => 'tipsy_tag')
        else
          facebox_link_to image_tag('force.png', :title => 'Force unload packages'),:url => unload_packages_manifest_path(manifest,:lr=>lr),:method => :get
        end
      elsif type == 'action' && ManifestLr::STATUS_LOADED == status && manifest.can_be_force_undo_loaded?(current_user, lr)
        facebox_link_to image_tag('force.png', :title => 'Force undo loaded packages'),:url => load_packages_manifest_path(manifest,:lr=>lr, passing_type: 'undo_load'),:method => :get
      else
        ''
      end
    else
      if type=='status'
        if ManifestLr::STATUS_BEING_LOADED == status
          link_to status.titleize, packages_manifest_path(manifest, lr: lr)
        else
          status.titleize
        end
      elsif type == 'action' && [ManifestLr::STATUS_ADDED, ManifestLr::STATUS_BEING_LOADED].include?(status)
        String.new.tap do |out|
          if manifest.can_be_force_loaded?(current_user)  
            if !lr.confirmed?
              out << image_tag('force_load.png', :title => 'Consignment Not confirmed', :class => 'tipsy_tag')
            else
              out << facebox_link_to(image_tag('force_load.png', :title => 'Force load packages'),:url => load_packages_manifest_path(manifest,:lr=>lr),:method => :get)
            end
          end
          if ManifestLr::STATUS_BEING_LOADED == status && manifest.can_be_force_undo_loaded?(current_user, lr)
            out << facebox_link_to(image_tag('force.png', :title => 'Force undo partially loaded packages'),:url => load_packages_manifest_path(manifest,:lr=>lr, passing_type: 'undo_load'),:method => :get)
          end
        end.html_safe
      end
    end
  end

  def can_force_unload_lr_from_trip?(manifest, lr, status)
    return false if manifest.blank? || manifest.delivery?
    return false unless [ManifestLr::STATUS_DISPATCHED, ManifestLr::STATUS_BEING_UNLOADED].include?(status)
    return false unless manifest.can_be_force_unload_consignment_from_trip?(current_user)

    mlr = lr.manifest_lrs.detect { |mlr| mlr.manifest_id == manifest.id }
    mlr.present? && current_user.facility_ids.include?(mlr.exit_facility_id)
  end

  def manifest_lr_status(manifest, lr)
    status = lr.display_status_for_manifest(manifest)
  end

  def manifest_lr_package_scan_status_with_link(manifest, mlr)
    status = mlr.package_unload_status
    case status
    when ManifestLr::SCAN_STATUS_IN_PROGRESS, ManifestLr::SCAN_STATUS_COMPLETE
      link_to status.titleize, packages_manifest_path(manifest, lr: mlr.lr)
    else
      status.titleize
    end
  end

  def package_loading_status(manifest_package)
    if manifest_package.present? && manifest_package.loaded_at.present?
      "Loaded at %s by %s on %s" % [manifest_package.loading_facility.try(:full_name) || '-',
                                    manifest_package.loader.name,
                                    manifest_package.loaded_at.strftime('%d %b %Y, %I:%M%P')]
    end
  end

  def package_unloading_status(manifest_package)
    if manifest_package.present? && manifest_package.unloaded_at.present?
      "Unloaded at %s by %s on %s" % [manifest_package.unloading_facility.try(:full_name) || '-',
                                      manifest_package.unloader.name,
                                      manifest_package.unloaded_at.strftime('%d %b %Y, %I:%M%P')]
    end
  end

  def loading_status(package_label,consignment)
    return nil unless consignment.active_manifest.present?
    return nil unless consignment.active_manifest_lrs.present? 
    manifest_lr, manifest_package = consignment.active_manifest.fetch_manifest_lr_and_package_by_label(package_label)
    return package_loading_status(manifest_package).present?
  end

  def get_manifest_packages_loaded_count(consignment) 
    consignment.try(:active_manifest).try(:manifest_packages).to_a.flatten.compact.size
  end

  def get_manifest_packages_not_loaded_count(consignment)
    consignment.active_manifest.lrs.sum{|lr| lr.lr_contents.sum(&:units)} - consignment.try(:active_manifest).try(:manifest_packages).flatten.compact.size
  end

  def is_a_pass_through_consignment(manifest_lr, facility)
    manifest_lr.sub_manifest.try(:exit_facility_id) != facility.try(:id)
  end

  def unload_or_close_manifest_link(manifest, facility_ids)
    if manifest.can_be_unloaded?(facility_ids)
      if manifest.manifest_deps_packages.present? || (manifest.deps_incidents.present? && manifest.is_scan_complete == false)
        link_to image_tag('unload.png', :alt => 'Unload LRs', :title => 'DEPS Pending for Verification!', :class => 'tipsy_tag') 
      elsif manifest.check_gate_check_out_is_pending(current_user.facility_id)
        link_to image_tag('unload.png', :alt => 'Unload LRs', :title => "Gate Check Out pending in #{manifest.vehicle_available_at_facility_name}", :class => 'tipsy_tag')
      elsif manifest.gate_check_in_required?(current_user) && manifest.gate_check_in_not_recorded?
       link_to image_tag('unload.png', :alt => 'Unload LRs', :title => 'Gate Check In Not Recorded.', :class => 'tipsy_tag')
      elsif manifest.holds.present? || manifest.challan&.holds.present?
       link_to image_tag('unload.png', :alt => 'Unload LRs', :title => 'Trip/Challan is on Hold.', :class => 'tipsy_tag')
      else
       link_to image_tag('unload.png', :alt => 'Unload LRs', :title => 'Unload Consignments', :class => 'tipsy_tag') , unload_manifest_path(manifest)
      end
    elsif manifest.can_be_closed?(facility_ids)
      if manifest.manifest_deps_packages.present? || (manifest.deps_incidents.present? && manifest.is_scan_complete == false)
        link_to image_tag('unload.png', :alt => 'Close Trip', :title => 'DEPS Pending for Verification!', :class => 'tipsy_tag') 
      elsif manifest.check_gate_check_out_is_pending(current_user.facility_id)
        link_to image_tag('unload.png', :alt => 'Unload LRs', :title => "Gate Check Out pending in #{manifest.vehicle_available_at_facility_name}", :class => 'tipsy_tag')
      elsif manifest.gate_check_in_required?(current_user) && manifest.gate_check_in_not_recorded?
       link_to image_tag('unload.png', :alt => 'Unload LRs', :title => 'Gate Check In Not Recorded.', :class => 'tipsy_tag')
      elsif manifest.holds.present? || manifest.challan&.holds.present?
       link_to image_tag('unload.png', :alt => 'Close Trip', :title => 'Trip/Challan is on Hold.', :class => 'tipsy_tag')
      elsif manifest.manual_closure_required?
        facebox_link_to(image_tag('unload.png', :alt => 'Close Trip', :title => 'Close Trip', :class => 'tipsy_tag'), 
                                                        :url => close_trip_manual_manifest_path(manifest), :method => :get)
        #link_to image_tag('unload.png', :alt => 'Close Trip', :title => 'Close Trip', :class => 'tipsy_tag') , close_trip_manual_manifest_path(manifest)
      else
        link_to image_tag('unload.png', :alt => 'Close Trip', :title => 'Close Trip', :class => 'tipsy_tag') , unload_manifest_path(manifest)
      end
    end
  end

  def manifest_display_eta(manifest)
    if manifest.original_eta.present? && manifest.current_eta.present? && manifest.current_eta > manifest.original_eta
      ["#{formatted_date(manifest.original_eta, true)} (",  " #{formatted_date(manifest.current_eta, true)})"].safe_join_for_html("<b>Revised:</b>")
    elsif manifest.original_eta.present?
      "#{formatted_date(manifest.original_eta, true)}"
    elsif manifest.current_eta.present?
      "#{formatted_date(manifest.current_eta, true)}"
    else
      ""
    end
  end

  def print_list(manifest, user)
    arr = []
    return arr if manifest.blank?
    arr << 'trip_print'             if manifest.can_print_trip?(user)
    arr << 'picklist_print'         if manifest.can_print_pickup_list?(user)
    arr << 'product_details_print'  if manifest.can_print_product_details?(user)
    arr << 'lrs_label_print'        if manifest.can_print_lrs_label_print?(user)
    arr << 'manifest_print'         if manifest.can_print_manifest?(user)
    arr << 'loading_sheet_print'    if manifest.can_print_loading_sheet?(user)
    arr << 'unloading_sheet_print'  if manifest.can_print_unloading_sheet?(user)
    arr << 'crossdock_print'        if manifest.can_print_crossdock_print?(user)
    arr << 'eway_bills_details_print' if manifest.can_print_eway_bills_details_print?(user)
    arr << 'unload_summary_print'   if manifest.can_print_unload_summary?(user)
    arr << 'form_19_print'          if manifest.can_from_19_trip?(user)
    arr
  end

  def manifest_chargeable_list(manifest)
    trip_order = manifest.trip_order
    chargeable =  trip_order.present? && trip_order.try(:attached_vehicle_order).present? ? [trip_order.attached_vehicle_order] : 
                  trip_order.present? && trip_order.try(:automatic_charge_computation_required?) ? [trip_order] : []
    chargeable.uniq.compact
  end

  def can_create_transloading_trip(manifest)
    has_privilege?(:can_create_transloading_trip) && manifest.active? && manifest.dispatched? && manifest.is_full_load? && !manifest.outsourced_delivery? &&
     manifest.challan.present? && !manifest.challan.is_a?(VehicleOrder) && !manifest.can_be_closed?(current_user.facility_ids)
  end

  def can_create_challan_for_transloading_trip(manifest)
    has_privilege?(:can_create_transloading_trip) && !manifest.outsourced_delivery? && manifest.challan.present? && !manifest.challan.is_a?(VehicleOrder) &&
     manifest.child_trip.present? && !@manifest.child_trip.challan.present?
  end

  def can_procure_transloading_trip(manifest)
    has_privilege?(:can_create_transloading_trip) && manifest.parent_trip.present? && !manifest.challan.present?
  end

  def transloading_trip_can_be_dispatched?(manifest)
    has_privilege?(:can_create_transloading_trip) && !manifest.dispatched? && manifest.parent_trip.present? && manifest.challan.present?
  end

  def show_manifest_payments_link(manifest)
    manifest_chargeable_list(manifest).map { |chargeable|
      if (has_privilege?(:manage_receipts) || has_privilege?(:record_receipts)) && chargeable.edit_charge?
        link_to image_tag('payment.png', :alt => 'Payments', :title => 'Record Receipt', :class => 'tipsy_tag') ,  show_advance_paid_charges_path(chargeable_params(chargeable))
      elsif permitted_to?(:view, :charges)
        link_to image_tag('payment.png', :alt => 'Charges', :title => 'Show Receipt', :class => 'tipsy_tag') , multi_show_charges_path(chargeable_params(chargeable))
      end
    }.join(' ').html_safe #Safe
  end

  def show_manifest_charges_link(manifest)
    manifest_chargeable_list(manifest).map { |chargeable|
      if has_privilege?(:edit_trip_charges) && chargeable.edit_charge?
        link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Edit Charges', :class => 'tipsy_tag') , multi_edit_charges_path(chargeable_params(chargeable))
      elsif permitted_to?(:view, :charges)
        link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Show Charges', :class => 'tipsy_tag') , multi_show_charges_path(chargeable_params(chargeable))
      end
    }.join(' ').html_safe #Safe
  end

  def show_revision_charge(manifest,type="Weight",type_id=1)
    unless  [Invoice::SUBMITTED, Invoice::CLOSED].include?(manifest.trip_order.present? ? manifest.trip_order.try(:invoice).try(:status) : nil) || (manifest.trip_order.present? &&  manifest.trip_order.canceled?) 
      manifest.trip_order.present? && manifest.trip_order.automatic_charge_computation_required? ? facebox_link_to(image_tag('revision.png', alt: "Revision Charge", title: "Revision Charge", class: "tipsy_tag"), url: view_charge_revision_path(:type => type, :type_id => type_id, :chargeable_id => manifest.trip_order.id, :chargeable_type => manifest.trip_order.class.base_class.name),
                      method: :get) : nil
    end
  end

  def email_trip_lr_link(manifest)
    if manifest.lrs.detect { |c| c.confirmed? && !c.canceled? }.present?
      facebox_link_to image_tag("message.png", :alt => 'Email', :title => 'Email Trip Lrs', :class => 'tipsy_tag', :id => 'lr_email'), :url => email_trip_form_manifest_path(@manifest), :method => :get
    end
  end

  def email_submanifest_lr_link(sub_manifest)
    if sub_manifest.lrs.detect { |c| c.confirmed? && !c.canceled? }.present?
      facebox_link_to image_tag("message.png", :alt => 'Email', :title => 'Email Submanifest Lrs', :class => 'tipsy_tag', :id => 'lr_email_sm'), :url => email_submanifest_form_manifest_path(@manifest, sub_manifest_id: sub_manifest), :method => :get
    end
  end  

  def delivery_exception_list(current_company_id)
    delivery_exp_list = CategoryCode.list_for(DELIVERY_EXCEPTION_REASON_CODE, true, current_company_id)
    delivery_exp_list << ["Other", 0]
  end

  def can_add_new_stop?(manifest)
    manifest.line_haul? && manifest.active? && has_privilege?(:can_add_new_stop_to_trip)
  end

  def can_add_lrs_to_dispatched_trip_from_origin(manifest)
    return true unless manifest.present?
    return true if manifest.is_out_for_pickup? || manifest.delivery?
    return true unless manifest.dispatched?
    manifest.can_create_or_add_lr_on_trip(current_user)
  end
end