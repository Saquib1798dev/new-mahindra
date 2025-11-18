# == Schema Information
#
# Table name: transport_orders
#
#  id                                   :integer          not null, primary key
#  number                               :string(50)
#  is_full_load                         :boolean
#  notes                                :text
#  response_id                          :integer
#  service_provider_pickup_contact_id   :integer
#  service_provider_delivery_contact_id :integer
#  vehicle_id                           :integer
#  driver1_id                           :integer
#  driver2_id                           :integer
#  loading_supervisor_id                :integer
#  pickup_reported_by                   :string(100)
#  vehicle_arrived_at                   :datetime
#  loading_finished_at                  :datetime
#  pickup_notes                         :text
#  pickup_location                      :string(100)
#  delivered_by_driver_id               :integer
#  delivered_by_vehicle_id              :integer
#  delivered_at_location                :string(100)
#  is_damaged                           :boolean
#  is_shortage                          :boolean
#  delivery_notes                       :text
#  delivered_to_contact_name            :string(100)
#  delivery_reported_by                 :string(100)
#  delivered_at                         :datetime
#  vehicle_arrived_at_destination_at    :datetime
#  creator_id                           :integer
#  updater_id                           :integer
#  created_at                           :datetime
#  updated_at                           :datetime
#  request_id                           :integer
#  state                                :string(20)
#  consignor_address_id                 :integer
#  consignee_address_id                 :integer
#  is_pickup_from_door                  :boolean
#  is_drop_to_door                      :boolean
#  weight                               :decimal(12, 3)
#  weight_measure                       :string(255)
#  payment_mode                         :string(255)
#  truck_category_id                    :integer
#  serving_facility_at_origin_id        :integer
#  serving_facility_at_destination_id   :integer
#  base_charge                          :decimal(12, 3)
#  gc_or_lr_charge                      :decimal(12, 3)
#  service_charge                       :decimal(12, 3)
#  total_charge                         :decimal(12, 3)
#  service_provider_id                  :integer
#  distance                             :decimal(12, 3)
#  consignor_company_id                 :integer
#  consignor_company_name               :string(150)
#  consignor_address_line1              :string(255)
#  consignor_address_line2              :string(255)
#  consignor_city                       :string(50)
#  consignor_state                      :string(50)
#  consignor_pin                        :string(8)
#  consignor_name                       :string(100)
#  consignor_email                      :string(50)
#  consignor_phone                      :string(20)
#  consignee_company_id                 :integer
#  consignee_company_name               :string(150)
#  consignee_address_line1              :string(255)
#  consignee_address_line2              :string(255)
#  consignee_city                       :string(50)
#  consignee_state                      :string(50)
#  consignee_pin                        :string(8)
#  consignee_name                       :string(100)
#  consignee_email                      :string(50)
#  consignee_phone                      :string(20)
#  shipper_id                           :integer
#  consignor_address_line3              :string(255)
#  consignee_address_line3              :string(255)
#  is_pickup_recorded                   :boolean
#  creator_shipper_facility_id          :integer
#  service_name                         :string(20)
#  provided_service_option_id           :integer
#  invoice_number                       :string(1000)
#  type                                 :string(20)
#  fleet_owner                          :string(50)
#  fleet_owner_contact                  :string(100)
#  number_of_stops                      :integer
#  dispatch_date                        :datetime
#  due_date                             :datetime
#  reason_for_canceling                 :integer
#  reason_for_canceling_additional_text :string(255)
#  ready_for_pickup_at                  :datetime
#  original_eta                         :datetime
#  service_id                           :integer
#  consignment_value                    :decimal(12, 3)
#  rating_rule_id                       :integer
#  contract_id                          :integer
#  is_rate_copied_from_response         :boolean
#  invoice_id                           :integer
#  lane_id                              :integer
#  current_location_facility_id         :integer
#  volume                               :decimal(12, 3)
#  weight_per_cft                       :decimal(12, 3)
#  mediator_id                          :integer
#  number_of_pieces                     :string(20)
#  lr_contents_count                    :integer          default(0)
#  is_secondary                         :boolean          default(FALSE)
#  current_eta                          :datetime
#  tracking_hash                        :string(21)
#  seal_number                          :string(20)
#  seal_broken                          :boolean
#  parent_lr_id                         :integer
#  receiving_dock_location              :string(255)
#  shipping_dock_location               :string(255)
#  from_challan_id                      :integer
#  weight_updated_manually              :boolean
#  pending_charge_updates               :boolean
#  service_lane_id                      :integer
#  last_known_transit_point_id          :integer
#  advance_hire_percentage              :decimal(12, 3)
#  consignee_country_code               :string(2)
#  consigonor_country_code              :string(2)
#  ref1                                 :string(255)
#  ref2                                 :string(255)
#  pickup_expected_at                   :datetime
#  reason_for_delay                     :integer
#  reason_for_delay_text                :string(255)
#  volumetric_weight_input              :decimal(12, 3)
#  volumetric_weight_input_measure      :string(255)
#  attached_vehicle_id                  :integer
#  distance_ran                         :decimal(12, 3)
#  odometer_start                       :decimal(12, 3)
#  odometer_end                         :decimal(12, 3)
#  extra_hours                          :decimal(12, 3)
#  outsourced_from_lr_id                :integer
#  print_count                          :integer          default(0)
#  package_print_count                  :integer          default(0)
#  reason_for_delay_code_id             :integer
#  last_event_at                        :datetime
#  attached_vehicle_order_id            :integer
#  extn_attrs                           :binary(16777215)
#  archive                              :boolean          default(FALSE)
#  is_closed                            :boolean
#  volume_measure                       :string(10)
#
# Indexes
#
#  idx_transport_orders_on_sp_current_location               (service_provider_id,current_location_facility_id)
#  index_transport_orders_on_consignee_address_id            (consignee_address_id)
#  index_transport_orders_on_consignor_address_id            (consignor_address_id)
#  index_transport_orders_on_consignor_company_id            (consignor_company_id)
#  index_transport_orders_on_invoice_id                      (invoice_id)
#  index_transport_orders_on_invoice_number                  (invoice_number)
#  index_transport_orders_on_parent_lr_id                    (parent_lr_id)
#  index_transport_orders_on_request_id                      (request_id)
#  index_transport_orders_on_service_provider_id_and_number  (service_provider_id,number)
#  index_transport_orders_on_shipper_id_and_number           (shipper_id,number)
#  index_transport_orders_on_tracking_hash                   (tracking_hash)
#

class LrsController < DesktopController
  before_action :get_booked_service_provider_response
  skip_before_action :get_booked_service_provider_response, only: [:manully_cancel_lrs, :cancel_lrs, :bulk_actions]
  before_action :set_menu_to_bookings
  before_action :get_lr, :except => [:new, :create, :new_lrs, :create_lrs, :record_event, :event_update, :assign_vehicle, :update_vehicle,:manully_cancel_lrs, :cancel_lrs, :bulk_actions ]
  before_action :check_access_for_multiple_lrs_create, only: [:new_lrs, :create_lrs]
  filter_access_to [:new, :create]

=begin
  def show
  end
=end

  def new
    challan = Challan.find_by_id params[:challan_id]
    if challan.present? && challan.can_create_trip_lr? && params[:lane_id].blank?
      flash[:error] = "Valid Lane is not present."
      redirect_to_referer_or_default(bookings_quotes_path)
    else
      @lr = Lr.build_lr_from_quote(@quote)
      @lr.build_lr_contents
      @lr_contents = @lr.lr_contents.select { |s| s.product_name.present? }
      @lr.from_challan_id = params[:challan_id] if params[:challan_id]
      @lr.lane_id = params[:lane_id] if params[:lane_id]
    end
  end

  def create
    params[:lr][:number] = nil if params[:lr].present? && params[:lr][:draft_lr] == "true"
    @lr = @quote.lrs.build(params[:lr]) if params[:lr].present?
    @lr.calculate_billable_weight(params[:lr])
    if @lr.present?
      repeated_inv = @lr.consignment_invoice.map(&:invoice_number).count_by{ |e| e }.select { |k, v| v > 1 }.keys
      if repeated_inv.blank? && @lr.create_and_record_pickup_if_required(current_user)
        slot, date = params[:delivery_appointment].present? && params[:delivery_appointment][:slot].split(',')
        @lr.update_delivery_slot!({appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i}) if date.present? && slot.present?
        @lr.create_or_update_transport_order_extension!(params[:toe])
        @lr.close_pickup_request_only if params[:lr][:draft_lr] != "true"
        flash[:notice] = "Successfully created consignment #{@lr.number}."
        challan = Challan.find_by_id params[:lr][:from_challan_id]
        if challan.present?
          challan.sync_lr_data
          redirect_to procurement_challan_path(challan.try(:response), challan )
        else
          redirect_to pickup_request_path(@quote)
        end
      else
        flash[:error] = "Duplicate Invoice Number entered - #{repeated_inv}" if repeated_inv.present?
        @lr.attributes = @quote.lrs.build(params[:lr]).attributes #flushing out all default values set by before create/save
        params["consignment_type"]= params["toe"]["consignment_type"]
        render :action => 'new'
      end
    else
      redirect_back_or_default(bookings_path)
    end
  end

  def new_lrs
    @consignments = [Lr.build_lr_from_quote(@quote)]
    @consignments.first.build_lr_contents
    @lr_contents = @consignments.first.lr_contents.select { |s| s.product_name.present? }
  end

  def create_lrs
    lrs_attrs = params[:quote].present? && params[:quote][:lrs_attributes].present? && params[:quote][:lrs_attributes].to_h.map{|k,v| v}

    if lrs_attrs.present? && @quote.create_lrs_from_quote(lrs_attrs, current_user, params[:draft] == "true", params[:compute_charge] == "true")
      flash[:notice] = "Successfully created consignments"
      redirect_back_or_default(bookings_path)
    else
      flash[:error] = "Unable to Create Consignmnets"
      redirect_to new_lrs_quote_lrs_path(@quote)
    end
  end

  def cancel_draft_lr
    lr = @quote.lrs.find_by_id(params[:id])
    if lr.present? && lr.destroy
      flash[:notice] = "Successfully cancelled consignments"
    else
      flash[:error] = "Unable to Cancel Consignmnets"
    end
    redirect_to new_lrs_quote_lrs_path(@quote)
  end

  def assign_vehicle
    if @quote.is_ftl?
      @lr = Lr.build_lr_from_quote(@quote)
      @lr.build_lr_contents
    else
      flash[:error] = "Vehicle can only be assigned for FTL requests."
      redirect_to bookings_path
    end
  end

  def update_vehicle
    if @quote.is_ftl?
      @lr = @quote.lrs.build(params[:lr]) if params[:lr].present?
      if @lr.present? && @lr.create_as_vehicle
        flash[:notice] = "Successfully assigned vehicle."
        redirect_to bookings_path
      else
        render :action => 'assign_vehicle'
      end
    else
      flash[:error] = "Vehicle can only be assigned for FTL requests."
      redirect_to bookings_path
    end
  end

  def cancel_lrs
  end

  def bulk_actions
    Rails.cache.clear
    Rails.logger.info("bulk_actions: #{params[:action_type]}")
    if params[:action_type].blank?
      flash[:notice] = "Please select an action type"
      redirect_to(request.referer || root_path) and return
    end
    case params[:action_type]
    when "bulk_dispatch_trips"
      bulk_dispatch_trips
    when "cancel_manually_lr"
      manully_cancel_lrs
    when "manully_create_secondary_challan"
      manully_create_secondary_challan
    else
      flash[:notice] = "Invalid action type"
      redirect_to(request.referer || root_path) and return
    end
  end

  private


  def manully_cancel_lrs
    Rails.cache.clear
    if current_user.has_privilege?(:cancel_manually_lr)
      lr_ids = params[:lr_ids].to_s.split(',').map(&:strip).map(&:to_i)
      Rails.logger.info("manully_cancel_lrs:: #{lr_ids}")
      if lr_ids.blank?
        flash[:error] = "No LR Number's provided."
        redirect_to(request.referer || root_path) and return
      end

      success_ids = []
      failed_ids = []
      error_messages = []

      lr_ids.each do |id|
        begin
          lr = Lr.find_by(number: id)

          if lr.blank?
            failed_ids << id
            # error_messages << "LR #{id}: Not found."
            next
          end

          params_data = {
            "reason_for_canceling" => "694",
            "transport_order_extension_attributes" => {
              "reason_for_canceling_text" => "Other",
              "id" => lr.transport_order_extension.try(:id)
            },
            "reason_for_canceling_additional_text" => "Canceling Not Used Lr"
          }

          if lr.cancel!(params_data)
            success_ids << id
          else
            mlr = ManifestLr.find_by(lr_id: lr.id)
            if mlr
              mlr.update(lr_id: nil)
              success_ids << id
            else
              failed_ids << id
            end
          end

        rescue => e
          failed_ids << id
          error_messages << "LR #{id}: Error - #{e.message}"
          Rails.logger.error("manully_cancel_lrs: LR #{id} failed - #{e.message}")
        end
      end

      flash[:notice] = []
      flash[:notice] << "Successfully canceled #{success_ids.size} LRs: #{success_ids.join(', ')}." if success_ids.any?
      flash[:error] = "Failed to cancel #{failed_ids.size} LRs: #{failed_ids.join(', ')}." if failed_ids.any?
      flash[:error] += "#{error_messages.join('<br>')}".html_safe if error_messages.any?
      redirect_to(request.referer || root_path)
    else
      flash[:notice] = "Permission Denied"
      redirect_to(request.referer || root_path)
    end
    Rails.cache.clear
  end

  def bulk_dispatch_trips
    Rails.cache.clear
    if current_user&.has_privilege?(:bulk_dispatch_trips)
      trip_ids = params[:lr_ids]
      Rails.logger.info("bulk_dispatch_trips lrs: #{trip_ids}")
      if trip_ids.blank?
        flash[:error] = "No LR IDs provided."
        redirect_to(request.referer || root_path) and return
      end
      trips = Manifest.where(id: trip_ids)
      success_ids = 0
      failed_ids = 0
      error_messages = []

        trips.each do |trip|
          begin
            if trip.blank?
              failed_ids << trip&.id
              error_messages << "LR #{failed_ids}: Not found."
              next
            end
            ev = trip.events.where(event_type: "DISPATCHED").first
            if ev.present?
              dispatched_attributes = {
                event_master_record_id: 11,
                description: ev.description,
                event_location_facility_id: ev.event_location_facility_id,
                event_location: ev.event_location,
                reported_by: ev.reported_by,
                creator_id: ev.creator_id,
                occurred_at: ev.occurred_at
              }

              trip.lrs.each do |lr|
                if lr.state == "created"
                  lr.dispatch!(dispatched_attributes)
                  success_ids += 1
                else
                  failed_ids += 1
                end
              end
            else
            error_messages << "DISPATCHED Event not found for this Trip: ##{trip&.id}"
            end
          rescue => e
            Rails.logger.error("Error dispatching Trip ##{trip&.id}: #{e.message}")
            error_messages << "Trip ##{trip&.id} failed: #{e.message}"
          end
        end
        if success_ids > 0
          flash[:notice] = "Successfully dispatched #{success_ids} LRs. Skipped #{failed_ids}."
        end

        if error_messages.any?
          flash[:notice] = error_messages.join(", ")
        end
      flash[:notice] = []
      flash[:notice] << "Trip ids not found #{trip_ids} ." if trips.count == 0
      flash[:notice] << "Successfully canceled #{success_ids} LRs." if success_ids > 0
      flash[:notice] << "Successfully canceled #{failed_ids} LRs." if failed_ids > 0
      Rails.logger.info("Error message: #{error_messages&.inspect}")
      flash[:notice] << error_messages&.join(" ")  if error_messages.any?
      flash[:notice] = flash[:notice].first
      redirect_to(request.referer || root_path)
    else
      flash[:notice] = "Permission Denied"
      redirect_to(request.referer || root_path)
     end
    Rails.cache.clear
  end

  def manully_create_secondary_challan
    Rails.cache.clear
    unless current_user&.has_privilege?(:manully_create_secondary_challan)
      flash[:notice] = "Permission Denied"
      redirect_to(request.referer || root_path) and return
    end

    trip_ids = params[:lr_ids].to_s.split(',').map(&:strip).map(&:to_i)
    Rails.logger.info("manully_create_secondary_challan:: #{trip_ids}")
    if trip_ids.blank?
      flash[:error] = "No Manifest IDs provided."
      redirect_to(request.referer || root_path) and return
    end

    success_count = 0
    failed_count = 0
    error_messages = []

    trip_ids.each do |id|
      begin
        manifest = Manifest.find_by(id: id)
        if manifest.blank?
          failed_count += 1
          error_messages << "Manifest ##{id} not found."
          next
        end

        event = manifest.events.where(event_type: Event::DISPATCHED).last
        if event.blank?
          failed_count += 1
          error_messages << "No DISPATCHED event found for Manifest ##{id}."
          next
        end

        manifest.lrs.each do |lr|
          begin
            user_id = event.creator_id
            facility_id = event.event_location_facility_id || manifest.origin_facility_id
            dispatch_time = event.occurred_at
            secondary_service_provider = manifest.secondary_service_provider

            lr.create_lastmile_transport_order!(
              user_id,
              facility_id,
              secondary_service_provider,
              dispatch_time
            )
            success_count += 1
          rescue => e
            failed_count += 1
            error_messages << "LR ##{lr.id} failed: #{e.message}"
            Rails.logger.error("Error creating secondary challan for LR ##{lr.id}: #{e.message}")
          end
        end
      rescue => e
        failed_count += 1
        error_messages << "Manifest ##{id} failed: #{e.message}"
        Rails.logger.error("Error processing Manifest ##{id}: #{e.message}")
      end
    end

    flash[:notice] = []
    flash[:notice] << "Successfully created #{success_count} last-mile transport orders." if success_count > 0
    flash[:notice] << "Failed to create #{failed_count} transport orders." if failed_count > 0
    flash[:notice] << error_messages&.join(" ")  if error_messages.any?
    flash[:notice] = flash[:notice].join('<br>').html_safe
    Rails.cache.clear
    redirect_to(request.referer || root_path)
  end

  def get_booked_service_provider_response
    @quote = Quote.find(params[:quote_id]) 
    @booked_service_provider_response = @quote.booked_service_provider_response if @quote.is_booked
    if @booked_service_provider_response.nil?
      flash[:notice] = "Quote R#{params[:quote_id]} is not booked."
      redirect_back_or_default(bookings_path)
    end
  end

  # TODO hack
  def bookings_path
    if current_user.is_tt?
      bookings_admin_quotes_path
    else
      if @quote.present? && @quote.is_booked? && @quote.booked_response.try(:service_provider_id) == current_company_id
        pickup_request_path(@quote)
      elsif @quote.is_full_load? 
        dashboard_quotes_path
      else
        bookings_quotes_path
      end
    end
  end

  def get_lr
    @lr = @quote.lrs.find(params[:id])
  end

  def check_access_for_multiple_lrs_create
    unless @current_user.has_privilege?(:create_consignment_from_request) && @quote.present?
      flash[:error] = "Sorry, you don't have access to create quote lr"
      redirect_back_or_default(bookings_path)
    end
  end

end
