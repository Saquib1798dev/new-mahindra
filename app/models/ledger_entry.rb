class LedgerEntry < ActiveRecord::Base
  # stampable
  
  CREDIT = "CR"
  DEBIT = "DR"
  ENTRY_TYPES = [CREDIT, DEBIT]

  ENTITY_TYPE_PAYMENT = "Payment"
  ENTITY_TYPE_INVOICe = "Invoice"


  belongs_to        :ledger
  belongs_to        :ledger_entry_entity,          :polymorphic => true



end

# == Schema Information
#
# Table name: ledger_entries
#
#  id                       :integer          not null, primary key
#  ledger_id                :integer
#  ledger_entry_entity_id   :integer
#  entry_type               :string(10)
#  description              :string(250)
#  amount                   :decimal(12, 3)
#  creator_id               :integer
#  updater_id               :integer
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  balance                  :decimal(12, 3)
#  ledger_entry_entity_type :string(255)
#
# Indexes
#
#  index_ledger_entries_on_ledger_id                  (ledger_id)
#  index_ledger_entries_on_payment_id_and_entry_type  (ledger_entry_entity_id,entry_type)
#
