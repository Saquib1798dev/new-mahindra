class FileUpload < ActiveRecord::Base
  # stampable
  include Notifiable
  include Xmlable

  INCOMING_FILE_DIR     = File.join(Rails.root, 'misc', 'file_uploaded', 'incoming')
  ERROR_FILE_DIR        = File.join(Rails.root, 'misc', 'file_uploaded', 'error')
  RESTART_FILE_DIR      = File.join(Rails.root, 'misc', 'file_uploaded', 'restart')
  PUBLIC_ERROR_FILE_DIR = File.join(Rails.public_path, 'file_upload_error')
  PUBLIC_ERROR_FILE_URL = "/file_upload_error"
  DONE_SUFFIX           = '.done'

  FILE_UPLOAD_STATUS_INITIAL    = 'initial'
  FILE_UPLOAD_STATUS_PROCESSING = 'processing'
  FILE_UPLOAD_STATUS_COMPLETED  = 'completed'
  SHIPX_ERROR_TITLE   = 'shipx_error'

  CREATE_REQUEST           = 'Create Request'
  CREATE_CONSIGNMENT       = 'Create Consignment'
  CREATE_PRODUCT           = 'Create Product'
  CREATE_CUSTOMER          = 'Create Customer/Facility'
  CREATE_VENDOR            = 'Create Service Provider/Facility'
  CREATE_VEHICLE           = "Create Vehicle"
  UPLOAD_DELIVERY          = 'Record Delivery'
  IMPORT_SERVICE_LANE      = 'Import Service Lane'
  IMPORT_SERVICE_LANE_CSV  = 'Import Service Lane CSV'
  IMPORT_FREIGHT_CHARGES_CSV   = 'Import Freight Charges CSV'
  IMPORT_FREIGHT_CHARGES   = 'Import Freight Charges'
  IMPORT_COMPANY_GROUP_CONTRACT = 'Import Company Group Contract'
  TRANSIT_UPDATE           = 'Transit Update'
  TRANSIT_DAY_REVISION     = 'Transit Day Revision'
  RATING_RULE_REVISION     = 'Rating Rule Revision'
  CT_TASK                  = 'Control Tower Task Upload'
  CONSOLIDATE_CONSIGNMENT  = 'Consolidate Consignment'
  ASSIGN_INVOICE           = 'Assign Invoice'
  IMPORT_CONSIGNMENT_EVENT = 'Import Consignment Event'
  REVISE_CUSTOMER_CHARGES  = 'Revise Customer charges'
  REVISE_BUYER_CHARGES     = 'Revise Vendor charges'
  CREATE_PICKUP_REQUEST    = 'Create Pickup Request'
  RECONCILIATION           = 'Reconciliation'
  FACILITY_PAIR_DISTANCE   = 'Facility Pair Distance'
  IMPORT_REGION            = 'Import Region'
  CREATE_TRIP              = 'Create Trip'
  CREATE_PLANNER           = 'Create Planner'
  IMPORT_ATTACHED_VEHICLE  = 'Import Attached Vehicle'
  ADD_LR_TO_INVOICE        = 'Add lr to invoice'
  ADD_POD_TO_INTERNAL_CONSIGNMENT = 'Add pod to internal consignment'
  ASSIGN_PACKAGE_ITEMS     = 'Assign Package Labels'
  UPLOAD_ADDITIONAL_REFS   = 'Import Additional Refs(LR)'
  UPLOAD_PAYMENTS          = 'Record Payments'
  IMPORT_SERVICE_ORDER     = 'Import Service Order'
  IMPORT_ADDITIONAL_REFS   = 'Import Additional Refs'
  PART_LOAD_TRACKING_IMPORT= 'Part Load Tracking Import'
  BULK_RECOMPUTE_CUSTOMER_CHARGES        = 'Bulk Recompute Customer Charges'
  BULK_RECOMPUTE_VENDOR_CHARGES          = 'Bulk Recompute Vendor Charges'
  IMPORT_PAYMENT_TID       =  'Import Payment Tid' 
  IMPORT_DRIVER            =  'Import Driver'
  IMPORT_LR_DELIVERY_APPOINTMENT   = 'Import Lr Delivery Appointment'
  IMPORT_CONTRACT          = 'Import Contract'
  CREATE_CHALLAN           = 'Create Challan'
  CREATE_PAYMENT_ACCOUNTS     = 'Create Payment Accounts'
  UPLOAD_CANCEL_CONSIGNMENT                 = 'Upload Cancel Consignment'
  UPDATE_CUSTOMER_REF_NUMBER_INVOICE = 'Update Customer Ref Number Invoice'
  ACTIONS_WITH_SHIPPER_ID = [CREATE_REQUEST, CREATE_CONSIGNMENT, CREATE_PRODUCT, CONSOLIDATE_CONSIGNMENT, ASSIGN_INVOICE, REVISE_CUSTOMER_CHARGES, CREATE_TRIP, CREATE_PICKUP_REQUEST, BULK_RECOMPUTE_CUSTOMER_CHARGES]

  SP_ENTRY_ACTIONS = [IMPORT_SERVICE_LANE, IMPORT_FREIGHT_CHARGES, IMPORT_FREIGHT_CHARGES_CSV, IMPORT_COMPANY_GROUP_CONTRACT, TRANSIT_UPDATE, TRANSIT_DAY_REVISION, IMPORT_CONSIGNMENT_EVENT, REVISE_BUYER_CHARGES, FACILITY_PAIR_DISTANCE, IMPORT_SERVICE_LANE_CSV, PART_LOAD_TRACKING_IMPORT, BULK_RECOMPUTE_VENDOR_CHARGES,IMPORT_PAYMENT_TID,IMPORT_DRIVER,IMPORT_LR_DELIVERY_APPOINTMENT,CREATE_PLANNER, UPLOAD_CANCEL_CONSIGNMENT, UPDATE_CUSTOMER_REF_NUMBER_INVOICE]
  SHIPPER_ENTRY_ACTIONS = [CREATE_CUSTOMER, CREATE_REQUEST, CREATE_CONSIGNMENT, CREATE_PICKUP_REQUEST, CREATE_PRODUCT, CONSOLIDATE_CONSIGNMENT, ASSIGN_INVOICE, REVISE_CUSTOMER_CHARGES, CREATE_TRIP, ASSIGN_PACKAGE_ITEMS, BULK_RECOMPUTE_CUSTOMER_CHARGES,CREATE_PLANNER, UPLOAD_CANCEL_CONSIGNMENT, UPDATE_CUSTOMER_REF_NUMBER_INVOICE]
  SHIPPER_LOGIN_SP_ENTRY_ACTIONS = SP_ENTRY_ACTIONS + [CONSOLIDATE_CONSIGNMENT, CREATE_PICKUP_REQUEST, CREATE_REQUEST]
  ACTION_MAP = { CREATE_CONSIGNMENT => { klass: LrImport, type: :master, max_rows: 1500, permission: "import_create_consignment" },
                 CREATE_PICKUP_REQUEST => { klass: PickupRequestImport, type: :transaction, max_rows: 1500, permission: "import_pickup_request" },
                 CREATE_PRODUCT => { klass: ProductImport, type: :master, max_rows: 1500, permission: "import_create_product" },
                 CREATE_CUSTOMER => { klass: CustomerImport, type: :master, max_rows: 1500, permission: "import_create_customer_or_facility" },
                 CREATE_VENDOR => {klass: CustomerImport, type: :master, max_rows: 1500, permission: "import_create_service_provider_or_facility" },
                 CREATE_VEHICLE => {klass: VehicleImport, type: :master, max_rows: 1500, permission: "import_create_vehicle" },
                 UPLOAD_DELIVERY => { klass: LrDeliveryImport, type: :transaction, max_rows: 1500, permission: "import_record_delivery" },
                 IMPORT_SERVICE_LANE => { klass: ServiceLaneImport, type: :master, max_rows: 1500, permission: "import_service_lane" },
                 IMPORT_SERVICE_LANE_CSV => { type: :master, max_rows: 1500, permission: "import_service_lane" },
                 IMPORT_FREIGHT_CHARGES => { klass: FreightContractImport, type: :master, max_rows: 1500, permission: "import_freight_charges" },
                 IMPORT_FREIGHT_CHARGES_CSV => { type: :master, max_rows: 1500, permission: "import_freight_charges" },
                 IMPORT_COMPANY_GROUP_CONTRACT => { klass: CompanyGroupContractImport, type: :master, max_rows: 1500, permission: "import_freight_charges" },
                 TRANSIT_UPDATE => {klass: TransitUpdate, type: :transaction, max_rows: 1500, permission: "import_transit_update" },
                 TRANSIT_DAY_REVISION => {klass: LaneServiceImport, type: :transaction, max_rows: 1500, permission: "import_transit_day_revision" },
                 RATING_RULE_REVISION => {klass: RateRevisionImport, type: :transaction, max_rows: 1500, permission: "import_rating_rule_revision" },
                 CT_TASK => {klass: CtTaskImport, type: :transaction, max_rows: 1500, permission: "import_ct_task_upload" },
                 CONSOLIDATE_CONSIGNMENT => {klass: ConsolidateConsignment, type: :transaction, max_rows: 1500, permission: "import_consolidate_consignment" },
                 ASSIGN_INVOICE => {klass: AssignInvoice, type: :transaction, max_rows: 1500, permission: "import_assign_invoice" },
                 IMPORT_CONSIGNMENT_EVENT => {klass: LrEventImport, type: :transaction, max_rows: 1500, permission: "import_consignment_event" },
                 REVISE_CUSTOMER_CHARGES => {klass: ReviseCustomerCharges, type: :transaction, max_rows: 1500, permission: "import_revise_customer_charges" },
                 REVISE_BUYER_CHARGES => {klass: ReviseBuyerCharges, type: :transaction, max_rows: 1500, permission: "import_revise_vendor_charges" },
                 CREATE_REQUEST => { klass: RequestImport, type: :transaction, max_rows: 1500, permission: "import_create_request" },
                 RECONCILIATION => { klass: ReconciliationImport, type: :transaction, max_rows: 50, permission: "import_reconciliation"},
                 FACILITY_PAIR_DISTANCE => { klass: FacilityPairDistanceImport, type: :master, max_rows: 1500, permission: "import_facility_pair_distance" },
                 IMPORT_REGION => { klass: RegionImport, type: :master, max_rows: 1500, permission: "import_region" },
                 CREATE_TRIP => { klass: TripImport, type: :transaction, max_rows: 1500, permission: "create_trip" },
                 CREATE_PLANNER => { klass: PlannerImport, type: :transaction, max_rows: 1500, permission: "import_create_planner" },
                 IMPORT_ATTACHED_VEHICLE => { klass: AttachedVehicleImport, type: :master, max_rows: 1500, permission: "import_attached_vehicle" },
                 ADD_LR_TO_INVOICE => { klass: AddLrToInvoiceImport, type: :master, max_rows: 1500 },
                 ADD_POD_TO_INTERNAL_CONSIGNMENT => { klass: AddPodToInternalConsignmentImport, type: :master, max_rows: 1500, permission: "can_upload_pods_to_internal_consignment" },
                 ASSIGN_PACKAGE_ITEMS => {klass: PackageItemImport, type: :transaction, max_rows: 1500, permission: "import_create_package_labels"},
                 UPLOAD_ADDITIONAL_REFS => { klass: LrAdditionalRefsImport, type: :transaction, max_rows: 1500, permission: "import_additional_refs" },
                 UPLOAD_PAYMENTS => { klass: RecordPaymentsImport, type: :transaction, max_rows: 1500, permission: "import_record_payments" },
                 BULK_RECOMPUTE_CUSTOMER_CHARGES => { klass: BulkRecomputeCustomerChargesImport, type: :transaction, max_rows: 1500, permission: "import_recompute_customer_charges" },
                 BULK_RECOMPUTE_VENDOR_CHARGES => { klass: BulkRecomputeVendorChargesImport, type: :transaction, max_rows: 1500, permission: "import_recompute_vendor_charges" },
                 IMPORT_SERVICE_ORDER => { klass: ServiceOrderImport, type: :transaction, max_rows: 1500, permission: "import_service_orders" },
                 IMPORT_ADDITIONAL_REFS => { klass: AdditionalRefsImport, type: :transaction, max_rows: 1500, permission: "import_additional_refs_generic" },
                 IMPORT_PAYMENT_TID => { klass: PaymentTidImport, type: :transaction, max_rows: 1500, permission: "import_payment_tid" },
                 IMPORT_DRIVER => { klass: DriverImport, type: :transaction, max_rows: 1500, permission: "import_driver" },
                 PART_LOAD_TRACKING_IMPORT => {klass: PartLoadTrackingImport, type: :transaction, max_rows: 1500, permission: "part_load_tracking_import"},
                 IMPORT_LR_DELIVERY_APPOINTMENT => {klass: LrDeliveryAppointmentImport, type: :transaction, max_rows: 1500, permission: "import_lr_delivery_appointment"},
                 IMPORT_CONTRACT => { klass: ContractImport, type: :master, max_rows: 1500, permission: "import_contract" },
                 CREATE_CHALLAN => { klass: ChallanImport, type: :transaction, max_rows: 1500, permission: "import_create_challan" },
                 CREATE_PAYMENT_ACCOUNTS => {klass: PaymentAccountImport, type: :master, max_rows: 1500, permission: "import_payment_accounts" },
                 UPLOAD_CANCEL_CONSIGNMENT => {klass: LrCancel, type: :transaction, max_rows: 1500, permission: "upload_cancel_consignment" },
                 UPDATE_CUSTOMER_REF_NUMBER_INVOICE => {klass: UpdateInvoice, type: :transaction, max_rows: 1500, permission: "update_customer_ref_number_invoice" }
               }


  has_attached_file                 :document, path: ":rails_root/misc/file_uploaded/incoming/:id_:basename.:extension", override_file_permissions: false
  after_post_process                :file_permission_hack
  # attr_protected                    :document_file_name, :document_content_type, :document_file_size
  validates_inclusion_of            :action,             :in => ACTION_MAP.keys
  validates_presence_of             :document_file_name, :on => :create
  validates_presence_of             :shipper_id, if: proc { |f| ACTIONS_WITH_SHIPPER_ID.include?(f.action) }
  validates_presence_of             :service_provider_id, if: proc { |f| current_user.present? && current_user.company.is_a?(Shipper) && SHIPPER_LOGIN_SP_ENTRY_ACTIONS.include?(f.action) && f.action != CONSOLIDATE_CONSIGNMENT}, :on => :create
  # validates_presence_of             :id, if: proc { |f| f.action == IMPORT_SERVICE_LANE || f.action == IMPORT_FREIGHT_CHARGES }
  belongs_to                        :shipper, class_name: 'Company'
  belongs_to                        :import_translation_header
  # belongs_to :quote_service_provider_response, :foreign_key => 'response_id', :class_name => 'QuoteServiceProviderResponse'
  validates_attachment_content_type :document,          :content_type => UPLOAD_CONTENT_TYPES,
                                    :message => "^Invalid file format; only xls, xlsx, ods and csv files allowed."

  validates_attachment_size         :document, :less_than => 3.megabytes, :message => '^Attachment size should be less than 3MB'
  validate                          :validate_file, on: :create, if: proc { |f| f.document_file_name.present? && f.document_file_size <= 3.megabytes && UPLOAD_CONTENT_TYPES.include?(document_content_type) }
  after_validation                  :clean_paperclip_errors
  has_many                          :events,                    :as => :eventable,  :dependent => :destroy
  has_many                          :message_details,           :as => :messageable

  attr_accessor                     :shipper_name, :service_provider_id, :current_user


  def self.valid_uploads(current_user)
    if current_user.employed_by.is_a?(ServiceProvider)
    ACTION_MAP.select { |name, options| current_user.has_privilege?(options[:permission])}.keys
    elsif current_user.employed_by.is_a?(Shipper)
      action_map = [CREATE_CONSIGNMENT, CONSOLIDATE_CONSIGNMENT, CREATE_REQUEST, CREATE_PICKUP_REQUEST, IMPORT_SERVICE_ORDER, IMPORT_ADDITIONAL_REFS, IMPORT_PAYMENT_TID]
      action_map = action_map & ACTION_MAP.select{|name, options| current_user.has_privilege?(options[:permission])}.keys
      action_map.map{|_action| [CREATE_CONSIGNMENT, CONSOLIDATE_CONSIGNMENT].include?(_action) ? [CREATE_CONSIGNMENT, CONSOLIDATE_CONSIGNMENT] : [_action, _action]}
    end
  end

  def process_uploaded_file(live_run=true, current_user, service_provider_id, file_upload)
    raise ShipxException.new('File has already been processed', self) if status == FILE_UPLOAD_STATUS_COMPLETED
    begin
      pre_process
      if ["Import Service Lane CSV", "Import Freight Charges CSV"].include?(action)
        @file_path = Rails.root.to_s + "/misc/file_uploaded/incoming/" + file_upload.id.to_s + "_" + file_upload.document_file_name
        @error_file_path, @error_file_name = get_error_file_name(file_upload)
        @file_path = @file_path.to_s.gsub('"', '\"')
        @error_file_path = @error_file_path.to_s.gsub('"', '\"')
        @error_file_name = @error_file_name.to_s.gsub('"', '\"')
        import_scripts(current_user, service_provider_id, @file_path)
      elsif ["Import Company Group Contract"].include?(action)
        importer(uploaded_file).group_process_document(live_run, current_user, service_provider_id)
      else
        importer(uploaded_file).process_document(live_run, current_user, service_provider_id)
      end
      post_process
    ensure
      @error_file.close if @error_file.present? && !@error_file.closed?
      @restart_file.close if @restart_file.present?
      @restart_read_file.close if @restart_read_file.present?
    end
  end

  def get_error_file_name(file_upload)
    basename = File.basename(file_upload.document_file_name)
    outdir = Rails.root.to_s + '/public/file_upload_error/'
    ext = File.extname(basename).presence
    error_file_name = (ext ? id.to_s + "_" + basename.split(".")[0..-2].join('.') : id.to_s + "_" + basename) + '_error' + ext.to_s
    path = outdir + error_file_name
    return path, error_file_name
  end

  def import_scripts(current_user, sp_id, f_path)
    if action == "Import Service Lane CSV"
      system "bundle exec rails runner lib/import/load_service_lane.rb #{current_user.id} #{sp_id} \"#{f_path}\" Y"
    else
      system "bundle exec rails runner lib/import/load_freight_charge.rb #{current_user.id} #{sp_id} \"#{f_path}\" Y"
    end
  end

  def creator_company
    @creator_company ||= creator.try(:company)
  end

  def record_error(title_fields, exception, incoming_rows, data_object, primary_str)
    @records_error += incoming_rows.size

    @error_file.puts(error_file_title_row(title_fields)) if @error_file.size == 0

    incoming_rows.each_with_index do |row, index|
      error_message = get_error_message(exception, data_object, index)
      @error_file.puts(CSV.generate_line(row + [error_message]))
    end

    @error_list << primary_str.to_s + " errored with #{exception.class}: #{exception.message}"
    log_error(exception)
  end

  def record_process_complete(primary_str)
    if @restart_file.present?
      @restart_file.puts(primary_str)
      @restart_file.flush
    end
    @error_file.flush if @error_file.present?
  end

  def increment_processed_rows
    @records_processed += 1
  end

  def master?
    action_hash = FileUpload::ACTION_MAP.detect{|k,v| k == self.action}.try(:last)
    action_hash.present? && action_hash[:type].present? && action_hash[:type] == :master
  end

  def delayed_queue
    master? ? 'master' : 'file'
  end

  def build_completion_event
    self.events.build(:creator_id => self.creator_id,
                      :updater_id => self.creator_id,
                      :description => "File #{document_file_name} Processed.",
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::COMPLETED).try(:id),
                      :occurred_at => self.updated_at
                      )
  end

  def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :document_file_name, :status, :shipper]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :document_file_name, :status, :shipper]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def sms_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :document_file_name, :status, :shipper]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def service_provider_facilities(event=nil)
    [[creator&.primary_facility], [], [creator_company&.primary_facility],
     [event.try(:event_location_facility_for, [creator_company&.id])]]
  end

  def customer_facilities(event=nil)
    [[], [], [shipper&.primary_facility], [event.try(:event_location_facility_for, [shipper&.id])]]
  end

  def shipx_customer
    @shipx_customer ||= case
                        when shipper.try(:shipx_customer?) then shipper
                        when creator_company.try(:shipx_customer?) then creator_company
                        else shipper.try(:shipx_customer) || creator_company.try(:shipx_company) || shipper || creator_company
                        end
  end

  def all_events(from_time=nil, to_time=nil,event_count=nil)
    evnts = events.sort_by(&:occurred_at)
    evnts = events.select { |e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time) } if from_time.present? || to_time.present?
    evnts = evnts.last(event_count) if event_count.present? && evnts.count >= event_count
    evnts
  end

  def completed?
    status == FILE_UPLOAD_STATUS_COMPLETED
  end

  def open_done_file
    return nil unless completed?
    klass = case document_content_type
           when ODS_TYPE then Roo::OpenOffice
           when XLS_TYPE then Roo::Excel
           when XLSX_TYPE then Roo::Excelx
           when CSV_TYPE then Roo::CSV
           else raise ShipxException.new("Unknown file type", self)
           end
    doc = klass.new(document.path, file_warning: :warning)
    doc.default_sheet = doc.sheets.first
    doc
  end

  private
  # access methods
  def document_base_name
    File.basename(uploaded_file, File.extname(uploaded_file))
  end

  def document_ext
    File.extname(uploaded_file)
  end

  def importer(file_name)
    _importer = nil
    begin
      _importer = importer_klass_name.new(self, open_file(file_name)) if importer_klass_name.present?
    rescue Exception => ex
      log_error(ex)
    end
    raise ShipxException.new("Unable to process the file", self) unless _importer.present?
    _importer
  end

  def importer_klass_name
    ACTION_MAP[action][:klass]
  end

  def uploaded_file
    document.path
  end

  def open_file(filename)
    case document_content_type
    when ODS_TYPE then klass = Roo::OpenOffice
    when XLS_TYPE then klass = Roo::Excel
    when XLSX_TYPE then klass = Roo::Excelx
    when CSV_TYPE then klass = Roo::CSV
    else raise ShipxException.new("Unknown file type", self)
    end
    doc = klass.new(filename)
    doc.default_sheet = doc.sheets.first
    doc
  end

  def copy_document_to_tmp_file
    Tempfile.new([document_base_name, document_ext]).tap do |file|
      begin
        file.write(Paperclip.io_adapters.for(document).read.force_encoding('utf-8').encode('utf-8'))
      ensure
        file.close
      end
    end
  end

  # validations
  def validate_file
    begin
      errors.add(:base, "Invalid file name") unless valid_file_name?
      validate_file_row_size
      # any more validations?
      errors.add(:base, "Uploading file should be a pipe separated csv file") if check_file_type
      call_importer_validations if errors.blank? && !(["Import Service Lane CSV", "Import Freight Charges CSV"].include?(action))
    rescue Exception => exception
      log_error(exception)
      errors.add(:base, "Unable to process the file. Please check if the file format matches the extension")
    end
  end

  def check_file_type
    ['Import Service Lane CSV', 'Import Freight Charges CSV'].include?(action) && !(File.extname(document_file_name) == ".csv")
  end

  def valid_file_name?
    !ACTIONS_WITH_SHIPPER_ID.include?(action) ||
      shipper_id.blank? || shipper.try(:code).blank? ||
      document_file_name.starts_with?(document.send(:cleanup_filename, shipper.code))
  end

  def call_importer_validations
    begin
      tmp_file = copy_document_to_tmp_file
      imp = importer(tmp_file.path)
      imp.valid? || imp.errors.each { |err| errors.add(:base, err) }
    ensure
      tmp_file.unlink if tmp_file.present?
    end
  end

  # processing helpers
  def pre_process
    restart_file_name = File.join(RESTART_FILE_DIR, "res.#{document_base_name}.csv")
    @restart_file = File.open(restart_file_name,'a')
    @restart_read_file = File.open(restart_file_name,'r') if @restart_file.size > 0

    error_file_name = File.join(ERROR_FILE_DIR, "err.#{document_base_name}.csv")
    @error_file = File.open(error_file_name, 'a')
    #@error_file = File.open(error_file_name, 'w')
    @error_list = []

    @public_error_file_name="#{document_base_name.split(/_(.+)/)[1]}_#{Time.current.strftime("%Y%m%d")}_#{rand(999999)}_#{id}.csv"
    @records_processed = 0
    @records_error = 0

    if @error_file.size > 0
      File.open(error_file_name, "r") do |err_file|
        @error_list << "Please check attached error file for details" #this is from an earlier run
        l = err_file.gets #header line
        while (l = err_file.gets) do
          @records_error += 1
        end
      end
    end

    self.status = FILE_UPLOAD_STATUS_PROCESSING
    save!
  end

  def post_process
    @error_file.close
    if @error_list.present?
      File.rename(@error_file.path, File.join(PUBLIC_ERROR_FILE_DIR, @public_error_file_name))
    else
      File.delete(@error_file.path)
    end
    @error_file = nil

    File.delete(@restart_file.path)
    @restart_file = nil

    send_inbox_message
    File.rename(uploaded_file, uploaded_file + DONE_SUFFIX)
    self.document_file_name += DONE_SUFFIX
    self.status = FILE_UPLOAD_STATUS_COMPLETED
    self.build_completion_event
    save!
  end

  # erro handling
  def send_inbox_message
    if File.exist?(@error_file_path.to_s) && !@error_file_name.blank?
      message_subject, message_body = message_for_script_load
    else
      message_subject = "#{action}: status for imported file #{document_file_name}"

      message_body = ""
      message_body << "Status report for file #{document_file_name} (#{action})\n"
      message_body << "File loaded by: #{creator.try(:name)} (#{creator.try(:email)})\n"
      message_body << "Number of records processed: #{@records_processed}\n"
      message_body << "Number of records successful: #{@records_processed - @records_error}\n"
      message_body << "Number of records error: #{@records_error}\n\n"

      if @error_list.present?
        update_attributes!({error_file_path: "#{PUBLIC_ERROR_FILE_URL + '/' + @public_error_file_name}"})
        message_subject << " (errors)"
        # message_body << @error_list.join("\n")
        message_body << "\n <a href=#{PUBLIC_ERROR_FILE_URL + '/' + @public_error_file_name}>Click here</a> to download error records.\n"
      end
    end

    message_detail= creator.message_details.build(
      :subject   => message_subject,
      :body      => message_body,
      :sender    => User.shipx_admin)
    message_detail.creation_type = 'SYSTEM'
    message_detail.recipients = [creator.try(:facility_id)].compact
    message_detail.save!

  end

  def message_for_script_load
    all_lines_count = (%x{wc -l "#{@file_path}"}.split.first.to_i - 1)
    failed_lines_count = (%x{wc -l "#{@error_file_path}"}.split.first.to_i - 1)
      message_subject = "#{action}: status for imported file #{document_file_name}"
      message_body = ""
      message_body << "Status report for file #{document_file_name} (#{action})\n"
      message_body << "File loaded by: #{creator.try(:name)} (#{creator.try(:email)})\n"
      message_body << "Number of records processed: #{all_lines_count}\n"
      message_body << "Number of records successful: #{all_lines_count - failed_lines_count}\n"
      message_body << "Number of records error: #{failed_lines_count}\n\n"

    unless failed_lines_count == 0
      update_attributes!({error_file_path: "#{PUBLIC_ERROR_FILE_URL + '/' + @error_file_name}"})
      message_subject << " (errors)"
      message_body << "\n <a href=#{PUBLIC_ERROR_FILE_URL + '/' + @error_file_name}>Click here</a> to download error records.\n"
    else
      message_body << "All records successfully created/updated.\n\n"
    end
    return message_subject, message_body
  end

  def log_error(exception)
    logger.error("ERROR >>>>>> #{exception.inspect}")
    backtrace = exception.backtrace.join("\n")
    logger.error("ERROR >>>>>> #{backtrace}")

    #ExceptionNotifier.notify_exception(exception, env: Rails.env) if Rails.application.config.shipx_notify_exception
  end

  def error_file_title_row(document_title)
    error_file_titles = document_title.dup
    unless error_file_titles.index(SHIPX_ERROR_TITLE.titleize).present?
      error_file_titles << SHIPX_ERROR_TITLE.titleize
    end
    CSV.generate_line(error_file_titles)
  end

  def get_error_message(exception, data_object, index)
    error_message = exception.present? && exception.message || "Exception in file import"
    if data_object.present?
      missing_fields = get_missing_fields(data_object[:header], data_object[:lines][index])
      error_message += ": #{missing_fields.join(', ')}." if missing_fields.present?
    end
    error_message
  end

  def get_missing_fields(header_object, line_object)
    missing_fields = []
    [header_object, line_object].each do |obj|
      missing_fields += obj[:missing_value_fields] if obj.present? && obj[:missing_value_fields].present?
    end
    missing_fields
  end

  def clean_paperclip_errors
    errors.delete(:document)
  end

  def validate_file_row_size
    action_hash = FileUpload::ACTION_MAP.detect{|k,v| k == self.action}.try(:last)
    max_rows = action_hash.present? ? action_hash[:max_rows] + 1 : 1501 #adding 1 for heading
    errors.add(:base, "The maximum allowed number of rows for file uploads is #{max_rows - 1} Rows.") if max_rows < document_file_row_size.to_f
  end

  def document_file_row_size
    path = self.document.queued_for_write[:original]&.path.presence || self.document.path
    path = path.gsub('.done', '')
    file_ext = File.extname(path)
    return if file_ext.blank? || !File.exist?(path)
    case file_ext
    when '.xlsx'
      # Roo::Excelx.new(path).count
      if self.action == "Import Company Group Contract"
        xlsx = Roo::Excelx.new(path)
        total_rows = xlsx.sheets.sum do |sheet_name|
          sheet = xlsx.sheet(sheet_name)
          last_row = sheet.last_row.to_i
          first_row = sheet.first_row.to_i
          data_rows = [last_row - first_row, 0].max
          data_rows
        end
        return total_rows
      else
        return Roo::Excelx.new(path).count
      end
    when '.csv'
      Roo::CSV.new(path).count
    when '.xls'
      begin
        Roo::Spreadsheet.open(path, extension: :xls).count
      rescue Zip::Error
        Roo::Spreadsheet.open(path).count
      end
    when '.ods'
      Roo::Spreadsheet.open(path, extension: :ods).count
    else
      1502
    end
  end

  def file_permission_hack
    self.document.queued_for_write.values.map { |f| File.chmod(436, f.path) }
  end
end

# == Schema Information
#
# Table name: file_uploads
#
#  id                           :integer          not null, primary key
#  document_file_name           :string(255)
#  document_content_type        :string(255)
#  document_file_size           :integer
#  document_updated_at          :datetime
#  action                       :string(255)
#  status                       :string(15)
#  shipper_id                   :integer
#  creator_id                   :integer
#  updater_id                   :integer
#  created_at                   :datetime
#  updated_at                   :datetime
#  error_file_path              :string(255)
#  import_translation_header_id :integer
#  reference_id                 :string(255)
#
