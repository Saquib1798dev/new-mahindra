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
#
# Indexes
#
#  index_attachments_on_attachable_type_and_attachable_id  (attachable_type,attachable_id)
#

module AttachmentsHelper
  def document_type_list(attachable, company_id=nil)
    company_id = company_id.presence || current_company.try(:id)
    Attachment.document_type_list(attachable, company_id)
  end
end
