class AsyncRequest < ActiveRecord::Base
  #attr_accessible 				:request, :creator_company_id, :criteria, :status, :remarks

   has_many               :attachments,     :as => :attachable,       :dependent => :destroy, :class_name => '::Attachment' 
   belongs_to             :company
   belongs_to             :privilege_group
  
  STATUS_INITIAL          = 'initial'
  STATUS_PROCESSING       = 'processing'
  STATUS_POD_GENERATED    = 'pod generated'
  STATUS_COMPLETED        = 'completed'

  GENERATE_POD_ZIP        = 'Generate Pod Zip'
  BULK_RECOMPUTE_RATE     = 'Bulk Recompute Rate'

  ACTION_MAP = { GENERATE_POD_ZIP => { :klass => 'PodZipAsyncRequest', :action => 'generate_pods_zip', :permission => "can_generate_pods_zip" },
                 BULK_RECOMPUTE_RATE   => { :klass => 'BulkRecomputeRateAsyncRequest', :action => 'bulk_recompute_rate', :permission => "can_bulk_recompute_charges" }
							 }

	validates_presence_of   :request
  validates_inclusion_of  :request, in: ACTION_MAP.keys 

  validate                :check_if_record_already_exist, on: :create

	def process_request(current_user)
		_model = Object.const_get ACTION_MAP[request][:klass]
		@model = _model.new(self, current_user) if (request == GENERATE_POD_ZIP || request == BULK_RECOMPUTE_RATE) && _model.present?
    _method = ACTION_MAP[request][:action]
		_permission = ACTION_MAP[request][:permission]
		@model.send(_method, criteria) if current_user.has_privilege?(_permission) && @model.present?
	end

	def criteria_json
  	ActiveSupport::JSON.decode(criteria)
  end

  def shipper_name(current_user)
  	_criteria = criteria_json
  	case request 
      when GENERATE_POD_ZIP
        shipper_name = _criteria['lr']['shipper_id'].present? ? Company.find(_criteria['lr']['shipper_id'])&.name : current_user&.company_name
      else
        shipper_name = nil
      end
    shipper_name
  end

  def service_provider_name(current_user)
  	_criteria = criteria_json
  	case request 
      when GENERATE_POD_ZIP
      	service_provider_name = _criteria['lr']['service_provider_id'].present? ? Company.find(_criteria['lr']['service_provider_id'])&.name : current_user&.company_name
      else
      	service_provider_name = nil
      end
      service_provider_name
  end

  def humanize_status
  	status&.humanize
  end

  def pod_zip_attachment
    attachments.where(document_type: Attachment::POD_ZIP_DOCUMENT_TYPE).last
  end

  def pod_zip_attachment_url
  	pod_zip_attachment&.document_url
  end

  def pod_zip_attachment_name
  	pod_zip_attachment&.document_file_name
  end
  def number
    self.read_attribute(:number).present? ? self.read_attribute(:number).to_s : "AR#{id.to_s}"
  end

  private

  def check_if_record_already_exist
    if AsyncRequest.where(criteria: criteria, :request => request, creator_company_id: creator_company_id, status: AsyncRequest::STATUS_INITIAL).present?
      errors.add(:base, 'Request is already done for same query, Please check the pods zip async request status list')
    end
  end
end


# == Schema Information
#
# Table name: async_requests
#
#  id                 :integer          not null, primary key
#  criteria           :text
#  request            :string(255)
#  status             :string(255)
#  creator_company_id :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  creator_id         :integer
#  updater_id         :integer
#  remarks            :string(255)
#
