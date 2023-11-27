class CostProvisionDetail < ProvisionDetail
  belongs_to  :revenue_provision_detail, foreign_key: :linked_detail_id

  def cost_contributer_charges
    charges = {}
    cost_contributers.map(&:cost_charges).each{ |cc| charges = charges.merge(cc){ |k, a_value, b_value| a_value + b_value }}
    charges
  end
end

# == Schema Information
#
# Table name: provision_details
#
#  id                     :integer          not null, primary key
#  type                   :string(60)
#  status                 :string(30)
#  provision_period_id    :integer
#  contract_id            :integer
#  linked_detail_id       :integer
#  transport_order_id     :integer
#  transport_order_number :string(60)
#  charges                :text
#  transaction_date       :datetime
#  provision_date         :datetime
#  ref1                   :string(255)
#  ref2                   :string(255)
#  ref3                   :string(255)
#  ref4                   :string(255)
#  ref5                   :string(255)
#  ref6                   :string(255)
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  facility_id            :integer
#  internal_order_id      :integer
#  is_active              :boolean          default(TRUE)
#  ref7                   :string(255)
#  ref8                   :string(255)
#  ref9                   :string(255)
#  line_items             :text
#  internal_order_number  :integer
#
# Indexes
#
#  index_provision_details_on_contract_id          (contract_id)
#  index_provision_details_on_facility_id          (facility_id)
#  index_provision_details_on_provision_period_id  (provision_period_id)
#  index_provision_details_on_transport_order_id   (transport_order_id)
#  index_provision_details_on_type_and_status      (type,status)
#
