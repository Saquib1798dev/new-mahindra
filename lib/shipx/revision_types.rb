module RevisionTypes
	Type = {
		1 => {
			"Consignment weight"  => [{"weight" => [:original_weight]},
										{"volume" => [:original_volume]}]
		},
		2 => {"Consignment charges" => [
									"freight charge",
									"loading charge",
									"unloading charge"]
		},
		3 => {"Consignment service provider" => [
												 "Service Provider",
												 "Vehicle#",
												 "Vehicle Type",
												 "driver"]
		},
		4 => {"Contract charges" => [
												 "Base Fuel Price"]
		}
	}
end