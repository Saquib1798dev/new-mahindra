class ImportTranslationDetail < ActiveRecord::Base
	belongs_to :import_translation_header
	validates_presence_of :field,:field_type,:field_value
	validates_uniqueness_of :field, scope: [:import_translation_header_id,:field_type]
	#validate :validate_field_value, :if => Proc.new{|dt| dt.field_type == ALTERNATE }
	validate :validate_field_in_list

	DEFAULT = 'Default'
	ALTERNATE = 'Alternate'
	CURRENT_TIME = 'current_time'

	def validate_field_in_list
		_class = FileUpload::ACTION_MAP[self.import_translation_header.import_type][:klass].column_titles
		_class_titles = _class.map{|c| c.last }
		unless _class_titles.include?(self.field)
			errors.add(:base, 'column name is not matched')
		end
	end

	def validate_field_value
		dts = self.import_translation_header.import_translation_details.select{|dt|  dt.field_type == ALTERNATE }
		if dts.map(&:field_value).map(&:downcase).include?(field_value.downcase)
			errors.add(:base, 'Column name already exists')
		end
	end
end

# == Schema Information
#
# Table name: import_translation_details
#
#  id                           :integer          not null, primary key
#  import_translation_header_id :integer
#  field                        :string(255)
#  field_type                   :string(255)
#  field_value                  :string(255)
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#
