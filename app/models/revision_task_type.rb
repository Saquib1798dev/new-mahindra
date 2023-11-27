class RevisionTaskType < ActiveRecord::Base
	include RevisionTypes
	belongs_to :task_type, class_name: 'Ct::TaskType'  
	scope :fetch_revision_task_types, ->(company_id) {joins(:task_type).where("ct_task_types.company_id = ? and ct_task_types.active = ?",company_id,true).order('created_at DESC')}

	validate :check_revision_task_types
	attr_accessor :current_user_id

	def revision_type_name
		RevisionTaskType::Type[revision_type_id].keys[0]
	end

	def is_editable?(revision_type_id)
		find_by_revision_type_id(revision_type_id).is_editable
	end

	private

	def check_revision_task_types
		company = User.find(current_user_id).employed_by     
	    revision_types = company.task_types.map{|tt| tt.revision_task_types.map(&:revision_type_id) }.flatten
		if id.present?
	      already_exsists = RevisionTaskType.find(id)
	      revision_types.delete_if{|v| v == already_exsists.revision_type_id}
	    end
	  	if revision_types.include?(revision_type_id)
	  		errors.add(:revision_type_id, " already assigned to some other task type")
	  	end
	end

end

# == Schema Information
#
# Table name: revision_task_types
#
#  id               :integer          not null, primary key
#  revision_type_id :integer
#  task_type_id     :integer
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime
#  updated_at       :datetime
#  is_editable      :boolean          default(FALSE)
#  is_default       :boolean          default(FALSE)
#
