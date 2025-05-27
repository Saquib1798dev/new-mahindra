class Attachment < ActiveRecord::Base
  POD_DOCUMENT_TYPE        = 'POD'
  POD_DOCUMENT_BACKSIDE    = 'POD BACKSIDE'
  EPOD_DOCUMENT_TYPE       = 'EPOD'
  SIGNATURE_DOCUMENT_TYPE  = 'SIGNATURE'
  INVOICE                  = 'INVOICE'
  GENERAL_DOCUMENT_TYPE    = 'GENERAL'
  LR_COPY_DOCUMENT_TYPE    = 'LR Copy'
  POD_ZIP_DOCUMENT_TYPE    = 'POD ZIP'
  VERIFIED_BY_SYSTEM       = 'SYSTEM'
  DEPS_DOCUMENT_TYPE       = 'DEPS'
  CONVERTED_FILE_PATH      = '/tmp'
  DIGITAL_SIGNED_DOCUMENT_TYPE = 'DIGITALLY_SIGNED_DOCUMENT'
  VEHICLE_RC_BOOK_DOCUMENT_TYPE = "RC Book"
  VEHICLE_FC_DOCUMENT_TYPE      = "Fitness Certificate"
  VEHICLE_INSURANCE_DOCUMENT_TYPE      = "Insurance"
  VEHICLE_PC_DOCUMENT_TYPE      = "Pollution Control"
  DRIVER_LICENSE_DOCUMENT_TYPE  = "License"


  LR_ENTITY_DOCUMENT_TYPE       = 'LR'
  CHALLAN_ENTITY_DOCUMENT_TYPE  = 'Challan'
  TRIP_ENTITY_DOCUMENT_TYPE     = 'Trip'
  REQUEST_ENTITY_DOCUMENT_TYPE  = 'Request'
  RESPONSE_ENTITY_DOCUMENT_TYPE = 'Response'
  RFP_ENTITY_DOCUMENT_TYPE      = 'RFP'
  VEHICLE_ENTITY_DOCUMENT_TYPE  = 'Vehicle'
  DRIVER_ENTITY_DOCUMENT_TYPE   = 'Driver'
  INVOICE_ENTITY_DOCUMENT_TYPE  = 'Invoice'
  TEMPLATE_ENTITY_DOCUMENT_TYPE = 'Template'
  COMPANY_ENTITY_DOCUMENT_TYPE  = 'Company'
  CONTRACT_ENTITY_DOCUMENT_TYPE = 'Contract'
  SUPPLEMENTARY_SERVICE_ORDER_ENTITY_DOCUMENT_TYPE = "SupplementaryServiceOrder"
  ASYNC_REQUEST_TYPE = "AsyncRequest"
  LRS_ZIP  = "LRS ZIP"

  NON_HUMANIZE            = [POD_DOCUMENT_TYPE, POD_DOCUMENT_BACKSIDE, EPOD_DOCUMENT_TYPE]
  VERIFIABLE_DOC_TYPES    = [POD_DOCUMENT_TYPE, EPOD_DOCUMENT_TYPE]
  GATE_CHECK_IN_DOCUMENT_TYPE = [VEHICLE_RC_BOOK_DOCUMENT_TYPE, VEHICLE_FC_DOCUMENT_TYPE, VEHICLE_INSURANCE_DOCUMENT_TYPE, VEHICLE_PC_DOCUMENT_TYPE, DRIVER_LICENSE_DOCUMENT_TYPE]
  include Xmlable

  has_attached_file       :document,   storage: :fog, styles: lambda { |a| a.instance.decide_styles }, override_file_permissions: false
  has_many                :events,          :as => :eventable,  :dependent => :destroy
  has_many                :message_details, :as => :messageable
  after_post_process      :file_permission_hack
  belongs_to              :attachable,          :polymorphic => true
  # attr_protected          :document_file_name,  :document_content_type, :document_file_size
  # attr_protected          :attachable_id,       :attachable_type
  #validates_presence_of   :document_file_name
  validates_presence_of   :document_file_name, :message => '^Please choose a file'
  #validates_inclusion_of  :document_type,       :in => DOCUMENT_TYPES + Vehicle::VEHICLE_DOCUMENT_TYPES + Documentation.form_list
  validates_uniqueness_of :document_type, scope: [:attachable_id, :attachable_type], :message => " is already attached", if: Proc.new{|f| ![DEPS_DOCUMENT_TYPE, GENERAL_DOCUMENT_TYPE].include?(f.document_type) }
  
  validates_inclusion_of :document_type,
             :in => proc { |cc| cc.document_types_plus_forms },
             :if => Proc.new { |attachment| attachment.document_type_changed?}

  validate                :validate_attachment_size
  #validate                :validate_document_type_uniqueness_of_attachable
  validate                :validate_attachment_extension
  do_not_validate_attachment_file_type :document
  #validates_attachment_content_type :document, :content_type => %w(image/jpeg image/jpg image/png application/pdf application/msword)
  after_create            :verify_document, 
                          :if => Proc.new{|f| [POD_DOCUMENT_TYPE, EPOD_DOCUMENT_TYPE].include?(f.document_type) && f.attachable.present? && f.attachable.is_a?(Lr)}

  after_initialize        :alter_paperclip_options
  before_destroy          :trigger_related_analytics_jobs
  after_create            :trigger_related_analytics_jobs
  after_create            :create_attachment_event

  def alter_paperclip_options
    # This majorly merges options in config file to options on document. This
    # necessarily doesn't mean those options will be used by paperclip as
    # some options may not have affect once paperclip attachment is initialized

    options = Rails.application.config.paperclip.send(paperclip_option_for.to_sym)
    self.document.options.deep_merge!(options) if options.present?
    self.paperclip_tag = Rails.application.config.paperclip.for_new if self.new_record?
    self.shipx_customer_id = shipx_customer_id
  end

  def paperclip_option_for
    @paerclip_option_for ||= if self.new_record?
                 Rails.application.config.paperclip.for_new
              elsif self.paperclip_tag.present? && Rails.application.config.paperclip.send(self.paperclip_tag.to_sym).present?
                 paperclip_tag.to_sym
              else
                 Rails.application.config.paperclip.for_nil
              end
  end

  def validate_attachment_size
    if (attachable_type == "Invoice" || attachable_type == "AsyncRequest") && document_type == Attachment::POD_ZIP_DOCUMENT_TYPE
      errors.add(:base, "Attachment size should be less than 2GB") if document.try(:size).to_i >= 2.gigabytes
    elsif document.try(:size).to_i >= 3.megabytes && document_type != Attachment::LRS_ZIP
      errors.add(:base, "Attachment size should be less than 3MB")
    end
  end

  def validate_attachment_extension
    if document_file_name.present? && File.extname(document_file_name).blank?
      errors.add(:base, "Invalid Format")
    end
  end

  def paperclip_tag
    return @paperclip_tag if @paperclip_tag.present?
    @paperclip_tag = self.read_attribute(:paperclip_tag) unless self.new_record?
    @paperclip_tag = Rails.application.config.paperclip.for_new if self.new_record?
    @paperclip_tag
  end

  def shipx_customer_id
    return @shipx_customer_id if @shipx_customer_id.present?
    @shipx_customer_id = self.read_attribute(:shipx_customer_id)
    @shipx_customer_id = attachable.shipx_customer&.id if !@shipx_customer_id.present? && attachable.respond_to?(:shipx_customer)
    @shipx_customer_id = current_user&.shipx_customer&.id unless @shipx_customer_id.present?
    @shipx_customer_id
  end

  def decide_styles
    styles = {}
    if IMAGE_CONTENT_TYPES.include?(self.document_content_type)
      styles[:medium] = "300x300>"
      styles[:thumb] = "100x100>"
      styles[:original] = resize
    end
    styles
  end

  def resize
    return "" if (attachable_type == "Invoice" || attachable_type == "AsyncRequest") && document_type == Attachment::POD_ZIP_DOCUMENT_TYPE || document_type == Attachment::LRS_ZIP
    if self.document.size >= 3.megabytes
      "3000x3000"
    else
      ""
    end
  end

  def has_thumbnail?
    document.present? && IMAGE_CONTENT_TYPES.include?(document_content_type)
  end

  def thumbnail_uri
    if has_thumbnail?
      document.url(:thumb)
    else
      "/images/default_thumbnail.png"
    end
  end

  def document_url #added this for service order json responses
    document.url
  end

  def trigger_related_analytics_jobs
    # We will enhance this later if there are different attachables or document types involved.
    # Not using send later because only one analytics job need to be added.
    return unless attachable.is_a?(Lr) && [EPOD_DOCUMENT_TYPE, POD_DOCUMENT_TYPE].include?(document_type)
    if SidekiqWorker.is_worker_active?(TriggerAnalyticsJobForPodDocumentsWorker)
      Rails.logger.info("Attachment---trigger_related_analytics_jobs---TriggerAnalyticsJobForPodDocumentsWorker---")
      TriggerAnalyticsJobForPodDocumentsWorker.perform_async(attachable.id, attachable.class.name)
    else
      Rails.logger.info("Attachment---trigger_related_analytics_jobs---DelayedJob---")
      attachable.send_later(:trigger_analytics_job_for_pod_propagatable_documents)
    end
  end

  def self.valid_type?(attachable_obj, document_type, current_company_id, ignore_status_check=false)
    return if document_type.blank?
    document_types(attachable_obj, current_company_id, ignore_status_check).detect{|dt| dt.to_s.downcase == document_type.to_s.downcase }.present?
  end

  def self.reference_type(attachable_obj)
    case attachable_obj
    when Lr then LR_ENTITY_DOCUMENT_TYPE
    when Manifest then TRIP_ENTITY_DOCUMENT_TYPE
    when Request then REQUEST_ENTITY_DOCUMENT_TYPE
    when Quote then REQUEST_ENTITY_DOCUMENT_TYPE
    when Response then RESPONSE_ENTITY_DOCUMENT_TYPE
    when ProposalRequestHeader then RFP_ENTITY_DOCUMENT_TYPE
    when VehicleOrder then [VEHICLE_ENTITY_DOCUMENT_TYPE , LR_ENTITY_DOCUMENT_TYPE]
    when Vehicle then VEHICLE_ENTITY_DOCUMENT_TYPE
    when Challan then CHALLAN_ENTITY_DOCUMENT_TYPE
    when Invoice then INVOICE_ENTITY_DOCUMENT_TYPE
    when Driver then DRIVER_ENTITY_DOCUMENT_TYPE
    when TemplateMaster then TEMPLATE_ENTITY_DOCUMENT_TYPE
    when AttachmentInprogress then LR_ENTITY_DOCUMENT_TYPE
    when ServiceProvider then COMPANY_ENTITY_DOCUMENT_TYPE
    when Shipper then COMPANY_ENTITY_DOCUMENT_TYPE
    when Contract then CONTRACT_ENTITY_DOCUMENT_TYPE
    when SupplementaryServiceOrder then SUPPLEMENTARY_SERVICE_ORDER_ENTITY_DOCUMENT_TYPE
    when AsyncRequest then ASYNC_REQUEST_TYPE
    when VehicleAvailability then [DRIVER_ENTITY_DOCUMENT_TYPE, VEHICLE_ENTITY_DOCUMENT_TYPE]
    when CheckListResponseDetail then [VEHICLE_ENTITY_DOCUMENT_TYPE, DRIVER_ENTITY_DOCUMENT_TYPE]
    else
      attachable_obj.try(:class).try(:name).to_s
    end
  end

  def self.document_type_list(attachable_obj, current_company_id, ignore_status_check=false)
    document_types(attachable_obj, current_company_id, ignore_status_check).map { |d| [d, d] }

  end

  def self.document_types(attachable_obj, current_company_id, ignore_status_check=false)
    reference_type = Attachment.reference_type(attachable_obj)
    attachable_obj.respond_to?(:document_types) ? 
          attachable_obj.document_types(current_company_id, ignore_status_check) :
          document_types_for(reference_type, current_company_id, ignore_status_check)
  end

  def self.document_types_for(type, current_company_id, ignore_status_check=false)
    types = [type].flatten.compact.uniq.map(&:upcase)
    CategoryCode.code_objects_for("DocumentType", current_company_id).
	    select{|dt| types.include?(dt.reference_1.to_s.upcase)}.
            map(&:name).compact
  end
  def document_types_plus_forms
    company = attachable.shipx_customer if attachable.respond_to?(:shipx_customer)
    company = current_user.try(:shipx_customer) if company.blank?
    entity = Attachment.reference_type(attachable)
    Attachment.document_types_for(entity, company, ignore_status_check=true) + Documentation.form_list + GATE_CHECK_IN_DOCUMENT_TYPE
  end

  def current_user
    return unless Attachment.respond_to?(:stamper_class) && Attachment.stamper_class.respond_to?(:stamper)
    User.find_by_id(Attachment.stamper_class.stamper) if Attachment.stamper_class.stamper.present?
  end


  def file_permission_hack
    self.document.queued_for_write.values.map { |f| File.chmod(436, f.path) }
  end

  def verify_document
    return if verification_attempted?
    is_pdf = document_content_type.include?('application/pdf')
    if SidekiqWorker.is_worker_active?(UpdateAttachmentVerificationStatusWorker)
      Rails.logger.info("Attachment---verify_document---UpdateAttachmentVerificationStatusWorker---")
      UpdateAttachmentVerificationStatusWorker.perform_async(self.id, is_pdf)
    else
      Rails.logger.info("Attachment---verify_document---DelayedJob---")
      self.send_later(:update_verification_status, is_pdf)
    end
  end

  def save_and_create_pod_event
    pod_types_list = Attachment.document_type_list(attachable, [current_user.company.id, nil]).flatten.uniq
    Attachment.shipx_transaction do
      self.save!
      if  ([POD_DOCUMENT_TYPE, EPOD_DOCUMENT_TYPE].include?(document_type) || pod_types_list.include?(document_type)) && (attachable.is_a?(Lr) || attachable.is_a?(VehicleOrder))
        _attachable = attachable.is_a?(Lr) ? attachable : attachable.requestable
        if document_type == EPOD_DOCUMENT_TYPE
          _attachable.record_pod_event!(current_user.try(:facility), current_user.try(:id), Time.current, 'EPOD Copy Received', Event::EPOD_COPY_RECEIVED)
        else
          _attachable.record_pod_event!(current_user.try(:facility), current_user.try(:id), Time.current, 'Scanned POD Copy Received', Event::POD_COPY_RECEIVED)
        end
      end
    end
  end

  def extract_barcode_from_pdf(_path)
    pdf_file   = Magick::ImageList.new(_path)
    _file_name = CONVERTED_FILE_PATH+"/temp_converted_#{creator_id}_#{document_file_name.split(".").first}"
    _ext       = ".jpg"

    img_arr    = pdf_file.write(_file_name + _ext)
    return [] unless img_arr.present?
    barcodes   = []
    _files     = []

    if img_arr.size < 2
      _files << _file_name + _ext
    else
      for i in 0..img_arr.size-1 do
        _files << _file_name + "-#{i}" + _ext
      end
    end

    _files.each do |_file|
      barcodes << extract_values_from_img(_file)
      File.delete(_file)
    end
    barcodes.flatten.uniq
  end

  def update_verification_status(is_pdf=false)
    return if is_verified?
    return if attachable.is_a?(Lr) && !attachable.delivered?
    if is_pdf
      return unless Rails.application.config.validate_pdf_pod
    else
      return unless Rails.application.config.validate_jpeg_pod
    end

    _path = fog_temp_file_path
    return unless _path.present?

    barcode_values = is_pdf ? extract_barcode_from_pdf(_path) : extract_values_from_img(_path)
    if barcode_values.present? && barcode_values.include?(attachable.try(:number))
      self.update_attributes(is_verified: true, verified_by: VERIFIED_BY_SYSTEM)
      if attachable.respond_to?(:create_general_event)
        facility = attachable.consignee_address.presence || attachable.serving_facility_at_destination.presence
        attachable.create_general_event({reported_by: VERIFIED_BY_SYSTEM, location_type: 'event_facility', event_location_facility_id: facility.try(:id), event_location: facility.try(:name)}, Event::EPOD_COPY_VERIFIED)
      end
    end
  end

  def extract_values_from_img(img)
    input = Magick::Image.read(img).first
    begin
      input.format = 'PGM'
      image = ZBar::Image.from_pgm(input.to_blob)
    rescue
      input.format = 'JPEG'
      image = ZBar::Image.from_jpeg(input.to_blob)
    end

    values = []
    image.process.each do |result|
      values << result.data
    end
    return values
  end

  def destroy_attachment
    reference_type = Attachment.reference_type(attachable)    
    if reference_type == "Company"
      self.destroy
    else
      Attachment.transaction do
        create_delete_event && self.destroy
      end
    end
  end

  def create_delete_event
    attachable.respond_to?(:create_general_event) &&
    attachable.create_general_event({description: "#{document_type} Attachment (#{document_file_name}) Deleted", creator_id: creator_id})
  end

  def extract_contents
    #read the contents and return the stream
    Paperclip.io_adapters.for(document).read
  end

  def fog_temp_file_path
    Paperclip.io_adapters.for(document).path
  end

  def pod_event_type
    case document_type
    when Attachment::EPOD_DOCUMENT_TYPE then Event::EPOD_COPY_RECEIVED
    when Attachment::POD_DOCUMENT_TYPE then Event::POD_COPY_RECEIVED
    else nil
    end
  end

  def create_attachment_event
    Event.create!(eventable_type: "Attachment",
       eventable_id: id,
       creator_id: current_user.try(:id),
       event_type: Event::CREATED,
       event_master_record_id: EventMasterRecord.find_by_entity_type_and_name("Attachment", Event::CREATED).try(:id),
       occurred_at: Time.current,
       description: "#{document_type} document attached")
  end

  def customer_facilities(event = nil)
    return attachable.customer_facilities(event) if attachable.respond_to?(:customer_facilities)
    [[],[],[],[]]
  end

  def service_provider_facilities(event = nil)
    return attachable.service_provider_facilities(event) if attachable.respond_to?(:service_provider_facilities)
    [[],[],[],[],[]]
  end

  def shipx_message_xml(event=nil)
    methods = [:document_type, :attachable_type, :attachable_id]
    to_xml(skip_instruct: true, only: {}, methods: methods, include: {}, root: 'eventable')
  end

  def email_xml(event = nil)
    methods = [:document_type, :attachable_type, :attachable_id]
    to_xml(skip_instruct: true, only: {}, methods: methods, include: {}, root: 'eventable')
  end

  def sms_xml(event = nil)
    methods = [:document_type, :attachable_type, :attachable_id]
    to_xml(skip_instruct: true, only: {}, methods: methods, include: {}, root: 'eventable')
  end

end

# == Schema Information
#
# Table name: attachments
#
#  id                    :integer          not null, primary key
#  document_file_name    :string(255)
#  document_content_type :string(255)
#  document_file_size    :integer
#  document_updated_at   :datetime
#  document_type         :string(255)
#  attachable_id         :integer
#  attachable_type       :string(255)
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#  is_verified           :boolean          default(FALSE)
#  verified_by           :string(255)
#  paperclip_tag         :string(255)
#  shipx_customer_id     :integer
#
# Indexes
#
#  index_attachments_on_attachable_type_and_attachable_id  (attachable_type,attachable_id)
#
