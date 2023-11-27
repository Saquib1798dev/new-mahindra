class CostBatchHeader < BatchHeader
  has_many  :cost_provision_details, class_name: 'ProvisionDetail', foreign_key: :cost_batch_id

  def total_charge
    self.cost_provision_details.sum(:total_cost).to_f
  end
end

# == Schema Information
#
# Table name: batch_headers
#
#  id                  :integer          not null, primary key
#  type                :string(60)
#  batch_id            :string(60)
#  provision_header_id :integer
#  status              :string(60)
#  submitted_at        :datetime
#  completed_at        :datetime
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  doc_number          :string(60)
#  ref1                :string(255)
#  ref2                :string(255)
#  ref3                :string(255)
#
# Indexes
#
#  index_batch_headers_on_batch_id                      (batch_id)
#  index_batch_headers_on_type_and_provision_header_id  (type,provision_header_id)
#
