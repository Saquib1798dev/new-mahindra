<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:key name="k" match="consignee-city" use="."/>

<xsl:template match="manifest">
	<xsl:for-each select="sub-manifests/sub-manifest">
		<xsl:apply-templates mode="sub-manifest" select="."/>
			<xsl:apply-templates mode="lr-heading" select="."/>
			<xsl:for-each select="lr">
			  <xsl:apply-templates mode="lr" select="."><xsl:with-param name="pos" select="position()"/></xsl:apply-templates>        
				<xsl:if test="not(consignee-city = following-sibling::lr[1]/consignee-city) or (position() mod 15 = 0)">
				  <p style="page-break-before: always"/><xsl:if test= "position() != last()"><xsl:apply-templates mode="lr-heading" select="../."/></xsl:if>
				  <xsl:if test= "position() = last()"><p style="text-align: right">---- END ----</p></xsl:if>
				</xsl:if>
			</xsl:for-each>
	<p style="page-break-before: always"/>
	</xsl:for-each>
</xsl:template>

<xsl:template match="*" mode="consignee">
  <xsl:apply-templates select="consignee-city[generate-id() = generate-id(key('k', .))]"/>
</xsl:template>

<xsl:template match="consignee-city">
  <xsl:value-of select="count(key('k', .))"/>
</xsl:template>


<xsl:template match="*" mode="sub-manifest">
<table>
	<tr>
		<td colspan="3"><b>CROSSDOCK</b></td>
		<td style="text-align: right;">
			<xsl:if test="true">
				REPRINT
			</xsl:if>
		</td>
		<td><b>Date : </b></td>
		<td style="text-align: right; width:22%;"><xsl:value-of select='../../date'/></td>
	</tr>
	<tr>
		<td><b>Manifest :</b></td>
		<td colspan="3"><xsl:value-of select='display-number'/>:<xsl:value-of select='../../lane'/></td>
		<td style="width:15%;"><b>Manifest Date:</b></td>
		<td style="text-align: right; width:19.5%;"><xsl:value-of select='../../manifest-date'/></td>
	</tr>
	<tr>
		<td style="width:12%;"><b>Vehicle# : </b></td>
		<td><xsl:value-of select='../../pickup-vehicle-number'/></td>
		<td><b>Status :</b></td>
		<td><xsl:value-of select='../../dispatch-event-status'/></td>
		<td colspan="2" rowspan="3" style="vertical-align: middle; border-left: 1px solid #CCC;">
			<strong><center>
				<img height="20" width="200"><xsl:attribute name="src"><xsl:value-of select='../../barcode-url'/></xsl:attribute></img><br/>
				Trip Sheet # <xsl:value-of select='../../number'/>
        	</center></strong>
    	</td>
	</tr>
	<tr>
		<td><b>Origin :</b></td>
		<td colspan="3"><xsl:value-of select='origin-code'/>, <xsl:value-of select='origin'/></td>
	</tr>
	<tr>
		<td><b>Destination:</b></td>
		<td colspan="3"><xsl:value-of select='destination-code'/>, <xsl:value-of select='destination'/></td>
	</tr>
</table>
<table>
	<tr>
		<td><b>Total# of Consignments :</b></td>
		<td style="text-align: center;"><xsl:value-of select='lr-count'/></td>
		<td><b>Total Packages: </b></td>
		<td style="text-align: center;"><xsl:value-of select='lrs-total-items'/></td>
		<td><b>BA: </b></td>
		<td style="text-align: center; width:200px;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
	</tr>
	<tr>
		<td><b>Total Volumetric Weight :</b></td>
		<td style="text-align: center;"><xsl:value-of select='lrs-total-volumetric-weight'/>   Tonnes</td>
		<td><b>Total weight: </b></td>
		<td style="text-align: center;"><xsl:value-of select='lrs-total-weight'/>   Tonnes</td>
		<td></td>
		<td></td>
	</tr>
</table>

<style>
table {
	width: 110%; 
	margin: 0 0; 
	border-collapse: collapse; 
    border:1px solid #CCC;
}
tr {
    border:none;
}
</style>

</xsl:template>

<xsl:template match="*" mode="lr-heading">
<table>
	<tr style="font-weight: bold;">
		<td style="width:60px;">LR#</td>
		<td style="width:45px;">Invoice #</td>
		<td style="width:40px;">REF1</td>
		<td style="width:70px;">Consignor</td>
		<td style="width:70px;">LR Origin</td>
		<td style="width:70px;">Consignee</td>
		<td style="width:70px;">LR Destination</td>
		<td style="width:50px;">Weight (kgs)</td>
		<td style="width:50px;">Vol Weight (kgs)</td>
		<td style="width:30px;"># Pkgs</td>
		<td style="width:50px;">Billable Weight (kgs)</td>
	</tr>
</table>
</xsl:template>

<xsl:template match="*" mode="lr">
<table>
	<tr>
		<td style="width:60px;"><xsl:value-of select='number'/></td>
		<td style="width:45px;"><xsl:value-of select='invoice_number'/></td>
		<td style="width:40px;"><xsl:value-of select='ref1'/></td>
		<td style="width:70px;"><xsl:value-of select='consignor-company-name'/></td>
		<td style="width:70px;"><xsl:value-of select='consignor-city'/></td>
		<td style="width:70px;"><xsl:value-of select='consignee-company-name'/></td>
		<td style="width:70px;"><xsl:value-of select='consignee-city'/></td>
		<td style="width:50px;"><xsl:value-of select='weight-in-kgs'/></td>
		<td style="width:50px;"><xsl:value-of select='volumentric-weight-in-kgs'/></td>
		<td style="width:30px;"><xsl:value-of select='number-of-packages'/></td>
		<td style="width:50px;"><xsl:value-of select='chargable-weight-in-kgs'/></td>
	</tr>
</table>
</xsl:template>
</xsl:stylesheet>