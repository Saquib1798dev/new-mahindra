class DocumentSignAudit < ActiveRecord::Base
  # attr_accessible :title, :body
end

# == Schema Information
#
# Table name: document_sign_audits
#
#  id               :integer          not null, primary key
#  attachment_id    :integer
#  certificate_used :string(255)
#  date_signed      :date
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  adapter_name     :string(255)
#
