<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
	<xsl:output method="html"/>

	<xsl:template match="vehicle-availability">
		<table class="invisible_table">
			<tr>
				<td>Vehicle Numbers</td>
				<td><xsl:value-of select='vehicle-number'/></td>
			</tr>
			<tr>
				<td>Vehicle Type</td>
				<td><xsl:value-of select='truck-category-name'/></td>
			</tr>
			<tr>
				<td>Driver Name</td>
				<td><xsl:value-of select='driver-name'/></td>
			</tr>
			<tr>
				<td>Driver Mobile Number</td>
				<td><xsl:value-of select='driver-mobile-number'/></td>
			</tr>
			<tr>
				<td>Status</td>
				<td><xsl:value-of select='readable-status'/></td>
			</tr>
			<tr>
				<td>Notes</td>
				<td><xsl:value-of select='notes'/></td>
			</tr>
			<tr>
				<td>Created By</td>
				<td><xsl:value-of select='created-by'/></td>
			</tr>
			<tr>
				<td>Party Name</td>
				<td><xsl:value-of select='service-provider-name'/></td>
			</tr>
			<tr>
				<td>Available Date</td>
				<td><xsl:value-of select='available-date'/></td>
			</tr>
			<tr>
				<td>Available At Facility</td>
				<td><xsl:value-of select='available-at-facility-name'/></td>
			</tr>
			<tr>
				<td>Available At City</td>
				<td><xsl:value-of select='available-at-city-name'/></td>
			</tr>
			<tr>
				<td>Available At State</td>
				<td><xsl:value-of select='available-at-city-name'/></td>
			</tr>
			<tr>
				<td>Checkin Time</td>
				<td><xsl:value-of select='checkin-time'/></td>
			</tr>
			<tr>
				<td>Current User Name</td>
				<td><xsl:value-of select='current-user-name'/></td>
			</tr>
			<tr>
				<td>Current User Facility Name</td>
				<td><xsl:value-of select='current-user-facility-name'/></td>
			</tr>
			<tr>
				<td>Current User Facility Address</td>
				<td><xsl:value-of select='current-user-facility-address'/></td>
			</tr>
			<tr>
				<td>Id number</td>
				<td><xsl:value-of select='id'/></td>
			</tr>
			<tr>
				<td>Ref 1</td>
				<td><xsl:value-of select='ref1'/></td>
			</tr>

			<tr>
				<td>Ref 2</td>
				<td><xsl:value-of select='ref2'/></td>
			</tr>
			<tr>
				<td>Ref 3</td>
				<td><xsl:value-of select='ref3'/></td>
			</tr>

			<tr>
				<td>Ref 4</td>
				<td><xsl:value-of select='ref4'/></td>
			</tr>

			<tr>
				<td>Ref 5</td>
				<td><xsl:value-of select='ref5'/></td>
			</tr>

			<tr>
				<td>Tyre Number</td>
				<td><xsl:value-of select='tyre-number'/></td>
			</tr>

			<tr>
				<td>Model Number</td>
				<td><xsl:value-of select='model-number'/></td>
			</tr>

			<tr>
				<td>Driver License Number</td>
				<td><xsl:value-of select='driver-license-number'/></td>
			</tr>
		</table>
	</xsl:template>
</xsl:stylesheet>