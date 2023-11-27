module ManifestDepsPackagesHelper
  
  def count_with_link_for_deps(lr_id, deps_type, manifest, count)
    count = count.to_i
    link_to_if !count.zero?, count, deps_lr_packages_mobile2_lrs_path(lr_id: lr_id, manifest: manifest, deps_type: deps_type)
  end

  def get_maifest_deps_packages(lr_id, deps_type, manifest)
  	return unless manifest.present? || deps_type.present?
  	
  	m_dps = manifest.manifest_deps_packages.where(manifest_id: manifest.id, lr_id: lr_id, deps_type: deps_type)
    m_dps.present? ? m_dps.map(&:package_label).join(',')  : ''
  end

  def count_with_toottip_for_deps(lr_id, deps_type, manifest, count)
    count = count.to_i
    tooltip = get_maifest_deps_packages(lr_id, deps_type, manifest)
    link_to_if !count.zero?, count, "#",  :title => tooltip
  end

  def count_with_link_for_deps_images(lr_id, manifest, count)
    return unless manifest.present? 
    
    tooltip = "Uploaded Photo(s): " + count.to_s
    link_to image_tag(('mobile2/photo-camera.png'), alt: 'Charges', title: tooltip, class: 'tipsy_tag'), deps_lr_images_mobile2_lrs_path(lr_id: lr_id, manifest: manifest)
  end

end
