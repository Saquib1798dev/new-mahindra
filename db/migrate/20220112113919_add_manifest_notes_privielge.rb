class AddManifestNotesPrivielge < ActiveRecord::Migration
  def up
    can_edit_notes = CompanyPrivilege.where(name: 'can_edit_notes', privilege_classification: 'Manifests').first
    CompanyPrivilege.create!(name: 'can_edit_notes', description: 'Can Edit Trip Notes', privilege_classification: 'Manifests') if can_edit_notes.blank?
  end

  def down
    CompanyPrivilege.where(name: 'can_edit_notes', privilege_classification: 'Manifests').map(&:destroy)
  end
end
