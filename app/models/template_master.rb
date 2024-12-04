class TemplateMaster < ActiveRecord::Base
  # stampable
  XSL_EXT   = 'xsl'
  XSLT_EXT  = 'xslt'
  API       = 'api'
  JSON_EXTN = 'json'
  TEMPLATE_TYPES  = [SMS, EMAIL, SHIPX_MESSAGE, SHIPX_PRINT, SHIPX_EXPORT,TERM, API, ANDROID_TEMPLATE]

  has_many               :custom_templates
  has_many               :attachments, :as => :attachable, :dependent => :destroy, :class_name => '::Attachment'
  has_many               :events,      as: :eventable,  dependent: :destroy
  validates_inclusion_of :template_type, in: TEMPLATE_TYPES
  validates_presence_of  :file_name, :template_name 
  validate               :supported_file_format?, if: proc { |x| x.file_name.present? }
  validate               :validate_type_and_template, if: proc { |x| x.template_name.present? && x.template_type.present? }

  def create_general_event(attrs, event_type = Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id],
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :description => attrs[:description])
  end


  private 
  def validate_type_and_template
    errors.add :template_name, "^Template Type and name does not match" unless TemplateHelper.validate_type_and_template(template_type, template_name)
  end

  def supported_file_format?
    if template_type == ANDROID_TEMPLATE 
      errors.add :file_name, "^Custom file should be an json" unless [JSON_EXTN].include?(file_extension)
    else
      errors.add :file_name, "^Custom file should be an xsl" unless [XSL_EXT, XSLT_EXT].include?(file_extension)
    end
  end

  def file_extension
    File.extname(file_name.strip)[1..-1]
  end

end

# == Schema Information
#
# Table name: template_masters
#
#  id            :integer          not null, primary key
#  template_type :string(50)
#  template_name :string(256)
#  name          :string(50)
#  description   :string(256)
#  file_name     :string(256)
#  creator_id    :integer
#  updater_id    :integer
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  idx_template_masters_on_temptype_tempname  (template_type,template_name)
#
