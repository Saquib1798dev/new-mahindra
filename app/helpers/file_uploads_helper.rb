# == Schema Information
#
# Table name: file_uploads
#
#  id                    :integer          not null, primary key
#  document_file_name    :string(255)
#  document_content_type :string(255)
#  document_file_size    :integer
#  document_updated_at   :datetime
#  action                :string(255)
#  status                :string(15)
#  shipper_id            :integer
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#  error_file_path       :string(255)
#

module FileUploadsHelper
  def get_transactions_for_user
    list = FileUpload.valid_uploads(current_user).presence || []
    list.delete(FileUpload::CREATE_TRIP) unless current_user.has_privilege?(:can_create_trip)
    return list if list.blank? || current_user.try(:company).is_a?(Shipper)
    list.delete(FileUpload::RECONCILIATION)
    list.delete(FileUpload::ADD_POD_TO_INTERNAL_CONSIGNMENT)
		list.delete(FileUpload::REVISE_CUSTOMER_CHARGES) if !has_privilege?(:edit_charges)
    list.delete(FileUpload::REVISE_BUYER_CHARGES) if !((shipper? && has_privilege?(:edit_charges))  || (service_provider? && has_privilege?(:edit_procurement_charges)))
    list
  end
end
