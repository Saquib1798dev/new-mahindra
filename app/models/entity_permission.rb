class EntityPermission < ActiveRecord::Base
  belongs_to :permissioned_entity, :polymorphic =>true
  belongs_to :company
  belongs_to :facility
end

# == Schema Information
#
# Table name: entity_permissions
#
#  id                       :integer          not null, primary key
#  permissioned_entity_type :string(50)
#  permissioned_entity_id   :integer
#  company_id               :integer
#  facility_id              :integer
#  creator_id               :integer
#  updater_id               :integer
#  created_at               :datetime
#  updated_at               :datetime
#  permission_bits          :integer
#  company_role_bits        :integer
#  facility_role_bits       :integer
#
# Indexes
#
#  permissioned_entity  (permissioned_entity_type,permissioned_entity_id)
#
