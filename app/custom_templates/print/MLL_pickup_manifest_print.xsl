<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>


<xsl:template match="manifest">
	<xsl:for-each select="sub-manifests/sub-manifest">
		<xsl:choose>
			<xsl:when test= "lrs-count &lt;= 25">
				<xsl:apply-templates mode="sub-manifest" select="."/>
				<xsl:apply-templates mode="lr" select="lr"/>
				<p style="text-align: right">Page 1 of 1</p>
			</xsl:when>
			<xsl:otherwise>
				<xsl:apply-templates mode="sub-manifest" select="."/>
				<xsl:for-each select="lr">
					<xsl:sort select="number"/>
					<xsl:apply-templates mode="lr" select="."/>
					<xsl:if test= "position() mod 25 = 0 or position() = last()">
						<xsl:choose>
							<xsl:when test= "../lrs-count mod 25 &lt; 12">
			                  <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 25)"/>of <xsl:value-of select="ceiling(../lrs-count div 25)"/></p>
			                </xsl:when>
							<xsl:otherwise>
								<p style="text-align: right">Page <xsl:value-of select="round(position() div 25)"/> of <xsl:value-of select="round(../lrs-count div 25)"/></p>
							</xsl:otherwise>
						</xsl:choose>
						<p style="page-break-before: always"/>
						<xsl:if test= "position() != last()">
							<xsl:apply-templates mode="sub-manifest" select="../."/>
						</xsl:if>
					</xsl:if>
				</xsl:for-each>
			</xsl:otherwise>
		</xsl:choose>
	<p style="page-break-before: always"/>
	</xsl:for-each>
</xsl:template>


<xsl:template match="*" mode="sub-manifest" >
<table>
	<tr>
		<td colspan="3"><b>PICKUP MANIFEST</b></td>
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
		<td style="text-align: center;"><xsl:value-of select='lrs-count'/></td>
		<td><b>Total Packages: </b></td>
		<td style="text-align: center;"><xsl:value-of select='lrs-total-items'/></td>
		<td><b>Total weight: </b></td>
		<td style="text-align: center;"><xsl:value-of select='lrs-total-weight'/>   Tonnes</td>
		<td><b>BA :</b></td>
		<td style="text-align: center;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
	</tr>
</table>
<table>
	<tr style="font-weight: bold;">
		<td style="width:25%;">LR#</td>
		<td style="width:20%;">LR Origin</td>
		<td style="width:20%;">LR Destination</td>
		<td style="width:20%;">Weight (kgs)</td>
		<td style="width:20%;"># Packages</td>
	</tr>
</table>

<style>
table {
	width: 100%; 
	margin: 0 0; 
	border-collapse: collapse; 
    border:1px solid #CCC;
}
tr {
    border:none;
}
</style>

</xsl:template>

<xsl:template match="*" mode="lr">
<table>
	<tr>
		<td style="width:25%;"><xsl:value-of select='number'/></td>
		<td style="width:20%;"><xsl:value-of select='consignor-city'/></td>
		<td style="width:20%;"><xsl:value-of select='consignee-city'/></td>
		<td style="width:20%;"><xsl:value-of select='weight'/></td>
		<td style="width:20%;"><xsl:value-of select='number-of-packages'/></td>
	</tr>
</table>

</xsl:template>

<xsl:template match="*" mode="total">
<table>
	<tr style="font-weight: bold;">
		<td colspan="2" style="width:50%;"></td>
		<td style="width:15%;">TOTAL</td>
		<td style="width:20%;"><xsl:value-of select='../lrs-total-weight'/>(Tonnes)</td>
		<td><xsl:value-of select='../lrs-total-items'/></td>
	</tr>
</table>

</xsl:template>
</xsl:stylesheet>