class ManifestDepsPackage < ActiveRecord::Base
  # attr_accessible :title, :body      

    belongs_to :manifest
    belongs_to :lr

    def self.lr_number(lr_id)
      lr_id.present? ? Lr.find_by_id(lr_id)&.number : "UNIDENTIFIED" 
    end

    def self.get_lr_total_count(lr_id)
      lr_id.present? ? Lr.find_by_id(lr_id)&.display_package_items.count : "0"
    end     
end

# == Schema Information
#
# Table name: manifest_deps_packages
#
#  id                  :integer          not null, primary key
#  manifest_id         :integer
#  lr_id               :integer
#  is_manifest_package :boolean
#  package_label       :string(255)
#  deps_type           :string(255)
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
