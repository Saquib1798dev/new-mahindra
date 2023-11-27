class CheckListResponseHeader < ActiveRecord::Base
	has_many :check_list_response_details
  belongs_to :check_list_header
  scope :fetch_active, ->(type,id) { joins(:check_list_response_details).where(response_type:type,response_type_id:id,"check_list_response_details.status"=>true)}
  #attr_accessible :check_list_header_id, :response_type, :response_type_id
  accepts_nested_attributes_for :check_list_response_details, :allow_destroy => true

  def self.create_or_check_list_response(params)
    data_entry_params = params[:data_entry].presence || params["data_entry"].presence
	  response_type = params[:response_type].presence || params["response_type"].presence
    response_type_id = params[:response_type_id].presence || params["response_type_id"].presence
    check_list_header_id = params[:check_list_header_id].presence || params["check_list_header_id"].presence
  transaction do
      @all_response = where(response_type:response_type, response_type_id:response_type_id)
      @all_response.each{|obj| obj.check_list_response_details.update_all(:status => false)} unless @all_response.blank?
      @clResponseHeader = find_or_initialize_by_check_list_header_id_and_response_type_and_response_type_id(check_list_header_id,response_type,response_type_id)
      @response_detail = data_entry_params.to_h.map { |key,value|  {  check_list_header_detail_id:key,response: value.is_a?(ActionDispatch::Http::UploadedFile) ? value.try(:original_filename) : value }}
      @clResponseHeader.check_list_response_details.build(@response_detail)
      @clResponseHeader.save!
      @response_detail = data_entry_params.to_h.each do |key, value|
        next unless value.is_a?(ActionDispatch::Http::UploadedFile)
        check_list_response_detail = @clResponseHeader.check_list_response_details.detect { |crd| crd.check_list_header_detail_id == key.to_i && crd.status && crd.response == value.original_filename }
        if check_list_response_detail.present?
          attachment = check_list_response_detail.build_attachment({"document_type"=>"GENERAL", "document" => value})
          attachment.save!
        end
      end
    end
  end

  def response
    response_type.classify.constantize.find_by_id(response_type_id) if response_type.present? && ["Vehicle", "SubscribedVehicle"].include?(response_type)
  end

  def self.show_popup(obj)
  	clid = where(response_type:obj.class.name,response_type_id:obj.id).order('created_at DESC')
  	clid
  end

  def response_details_for(check_list_detail_id)
    _cl_response_detail = check_list_response_details.detect { |clrd| clrd.check_list_header_detail_id == check_list_detail_id }
    _cl_response_detail.try(:response)
  end

  def self.last_checklist_response_for(cl_type, obj)
     where(response_type: obj.class.name, response_type_id: obj.id).joins(:check_list_header).where('check_list_headers.cl_type = ?', cl_type).last
  end

  def check_list_details
    list_details = check_list_response_details.preload(:check_list_header_detail).where(status:true)
    response_details = []
    list_details.each do |list_detail|
      response_details << { question: "#{list_detail&.check_list_header_detail&.question}" , response: "#{list_detail&.response}" }
    end
    response_details
  end
end

# == Schema Information
#
# Table name: check_list_response_headers
#
#  id                   :integer          not null, primary key
#  check_list_header_id :integer
#  response_type        :string(255)
#  response_type_id     :integer
#  creator_id           :integer
#  updater_id           :integer
#  created_at           :datetime
#  updated_at           :datetime
#  lat                  :string(255)
#  lng                  :string(255)
#
