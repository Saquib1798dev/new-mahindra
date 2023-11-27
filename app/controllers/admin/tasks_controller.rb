class Admin::TasksController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu

  def misc
  end

  def database
  end

  def clear_all
    if false && !Rails.application.config.shipx_production
        db_clear_all
        system("RAILS_ENV=#{Rails.env} rake xapian:rebuild_index models='Request Lr Company CompanyRelationship Challan PinCode Inventory Product Facility Manifest'")
      flash[:success] = "All data cleared"
    else
      flash[:notice] = "Action not allowed, please contact admin"
    end
    redirect_to :action => 'database'
  end

  def clear_transactional
    unless Rails.application.config.shipx_production
      db_clear_transactional
      #system("RAILS_ENV=#{Rails.env} rake xapian:rebuild_index models='Quote Lr Company CompanyRelationship Challan PinCode Inventory Product Inventory Manifest'")
      Rails.cache.clear if Rails.cache.is_a?(ActiveSupport::Cache::FileStore) || Rails.cache.is_a?(ActiveSupport::Cache::MemoryStore)
      flash[:success] = "All data cleared"
    else
      flash[:notice] = "Action not allowed, please contact admin"
    end
    redirect_to :action => 'database'
  end

  def update_search_index
    #system("RAILS_ENV=#{Rails.env} rake xapian:update_index")
    flash[:success] = "Search index updated"
    redirect_to :action => 'database'
  end

  def rebuild_search_index
    system("RAILS_ENV=#{Rails.env} rake xapian:rebuild_index models='Request Lr Company CompanyRelationship Challan PinCode Inventory Product Facility Manifest SupplementaryServiceOrder'")
    flash[:success] = "Search index recreated"
    redirect_to :action => 'database'
  end

  def settings
  end

  def cache_clear
    if Rails.cache.is_a?(ActiveSupport::Cache::FileStore) || Rails.cache.is_a?(ActiveSupport::Cache::MemoryStore)
      Rails.cache.clear
      flash[:success] = "Successfully cleared Cache"
    else
      flash[:notice] = "Current Cache Store cannot be cleared"
    end
    redirect_to :action => 'database'
  end

  private

  def db_clear_all
    tt = Company.transtech
    if tt
      Company.where("id != #{tt.id}").destroy_all
      Facility.where("company_id != #{tt.id}").destroy_all
      User.where("company_id != #{tt.id}").destroy_all
    else
      Company.delete_all
      Facility.delete_all
      User.delete_all
      FacilityUser.delete_all
    end

    CompanyRelationship.delete_all
    Service.delete_all
    ServiceOption.delete_all
    ProvidedService.delete_all
    ProvidedServiceOption.delete_all
    ServicedTruckCategory.delete_all
    ServicedState.destroy_all
    CoordinatePair.delete_all # delete Lane also..
    Driver.delete_all
    Vehicle.delete_all
    Contract.delete_all
    RatingRule.delete_all
    LaneService.delete_all
    Product.delete_all
    Rating.delete_all
    Role.delete_all
    db_clear_transactional
  end

  def db_clear_transactional
    # How to disable xapian while I am destroying model records?
    # Currently it puts 1 entry per record destroyed.
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE acts_as_xapian_jobs')
    ConsignmentContent.delete_all
    LrContent.delete_all
    LrPickDetail.delete_all
    ConsignmentHold.delete_all
    ProposalRequestHeader.delete_all
    Request.shipx_destroy_all
    Response.shipx_destroy_all
    ChargeLineItem.delete_all
    Payment.delete_all
    MessageDetail.delete_all
    ReceivedMessage.delete_all
    SentMessage.delete_all
    TransportOrder.delete_all
    TransportOrderExtension.delete_all
    TransportOrderCostRevenue.delete_all
    Manifest.delete_all
    ManifestStop.delete_all
    SubManifest.delete_all
    ManifestLr.delete_all
    ManifestPackage.delete_all
    PlannedStop.delete_all
    Event.delete_all
    EventNotificationAudit.delete_all
    Attachment.delete_all
    VehicleWeightRecord.delete_all
    Invoice.delete_all
    InvoiceChargeLineItem.delete_all
    InventoryAudit.delete_all
    Inventory.delete_all
    VehicleAvailability.delete_all
    BarcodedItem.delete_all
    PhoneGeolocation.delete_all
    Ct::Task.delete_all
    Ct::SubTask.delete_all
    Ct::TaskAudit.delete_all
    #Ct::Rostering.delete_all
    CheckListResponseDetail.delete_all
    CheckListResponseHeader.delete_all
    RevisionRequestDetail.delete_all
    RevisionRequestHeader.delete_all
    Hold.delete_all
    Extension.delete_all
    Reconciliation.delete_all
    ReconcileDetail.delete_all
    SpecialServiceLine.delete_all
    CodPayment.delete_all
    FileUpload.delete_all
    PackageItem.delete_all
    DynamicAttachedVehicle.delete_all
    SupplementaryServiceOrder.delete_all
    SupplementaryServiceOrderLine.delete_all
    Payment.delete_all
    LedgerEntry.delete_all
    Pod.delete_all
    InternalConsignmentPod.delete_all
    DepsIncident.delete_all
    DepsIncidentDetail.delete_all
    ManifestDepsPackage.delete_all
    ManifestLrDepsImage.delete_all
    ProvisionDetail.delete_all
    ProvisionPeriod.delete_all

    User.update_all(unsuccessful_login_attempts: 0)

    NumericRange.find_all_by_range_type("Lr").map { |nr| nr.reset_current! } #resetting lr_ranges
    NumericRange.find_all_by_range_type("InvoiceRef").map { |nr| nr.reset_current! } #resetting invoice_ranges
    NumericRange.find_all_by_range_type("Manifest").map { |nr| nr.reset_current! } #resetting manifest ranges
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE delayed_jobs')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE acts_as_xapian_jobs')
    ActiveRecord::Base.connection.execute('ALTER TABLE requests AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE responses AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE transport_orders AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE supplementary_service_orders AUTO_INCREMENT = 1')
    ActiveRecord::Base.connection.execute('ALTER TABLE manifests AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE vehicle_weight_records AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE sent_messages AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE received_messages AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE message_details AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE inventories AUTO_INCREMENT = 1')
    ActiveRecord::Base.connection.execute('ALTER TABLE invoices AUTO_INCREMENT = 1')
    ActiveRecord::Base.connection.execute('ALTER TABLE payments AUTO_INCREMENT = 1')
    ActiveRecord::Base.connection.execute('ALTER TABLE ct_sub_tasks AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE ct_tasks AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('ALTER TABLE ct_task_audits AUTO_INCREMENT = 500')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE consignment_invoices')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE otps')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE driver_tracking_statuses')
    #ActiveRecord::Base.connection.execute('TRUNCATE TABLE extensions')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE deps_incidents')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE deps_incident_details') 
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE api_metadata')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE pg_payments')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE market_vehicle_auths')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE content_charge_lines')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE reprocessable_api_requests')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE document_sign_audits')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE eta_computation_jobs')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE saved_report_statistics')
    ActiveRecord::Base.connection.execute('TRUNCATE TABLE operational_reasons')
  end

  def set_second_level_menu
    @show_second_level_menu = true
    if params[:action] == "settings"
      @selected_nav_link = "admin/settings"
    elsif params[:action] == "misc"
      @selected_nav_link = 'admin/misc'
    else
      @selected_nav_link = 'admin/tasks'
    end
  end

end
