class ImportTranslationHeader < ActiveRecord::Base
	
	TYPE_VALUE = {"Default"=> "Value",
				  "Alternate"=>"Column Name"}

	belongs_to :company
	has_many   :import_translation_details
	validates_presence_of :template_name,:import_type
	validates_uniqueness_of :template_name, scope: [:import_type,:company_id]
	validates_inclusion_of :import_type, :in =>FileUpload::ACTION_MAP.keys
end

# == Schema Information
#
# Table name: import_translation_headers
#
#  id            :integer          not null, primary key
#  company_id    :integer
#  import_type   :string(255)
#  template_name :string(255)
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
