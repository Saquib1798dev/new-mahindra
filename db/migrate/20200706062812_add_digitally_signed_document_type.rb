class AddDigitallySignedDocumentType < ActiveRecord::Migration
  def up
  	["Invoice"].each do |ref|
	    CategoryCode.create(name: "DIGITALLY_SIGNED_DOCUMENT",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "DIGITALLY_SIGNED_DOCUMENT",category: "DocumentType",reference_1: ref).blank?
    end
  end

  def down
  	["Invoice"].each do |ref|
  		CategoryCode.where(name: "DIGITALLY_SIGNED_DOCUMENT",category: "DocumentType", reference_1: ref).map(&:destroy) if CategoryCode.where(name: "DIGITALLY_SIGNED_DOCUMENT",category: "DocumentType", reference_1: ref).present?
  	end
  end
end
