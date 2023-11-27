class AddGalleryUploadPermissionForMobile2 < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "upload_from_gallery", description: "Can upload from Gallery (M)", privilege_classification: "Mobile - Browser")
  end

  def down
    CompanyPrivilege.where(name: "upload_from_gallery", description: "Can upload from Gallery (M)", privilege_classification: "Mobile - Browser").map(&:destroy)
  end
end
