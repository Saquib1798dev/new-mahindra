<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="manifest">
	<xsl:variable name="outbound_count" select="count(sub-manifests/sub-manifest/lr[is-outbound='true'])" />
	<xsl:variable name="inbound_count" select="count(sub-manifests/sub-manifest/lr[is-outbound='false'])" />
	<xsl:if test='$outbound_count != 0'>
		<xsl:for-each select="sub-manifests/sub-manifest">
			<xsl:choose>
				<xsl:when test= "$outbound_count &lt;= 10">
					<xsl:apply-templates mode="sub-manifest-for-delivery" select="."/>
					<xsl:for-each select="lr[is-outbound='true']">
						<xsl:apply-templates mode="lr" select="."/>
					</xsl:for-each>
					<p style="text-align: right">Page 1 of 1</p>
				</xsl:when>
				<xsl:otherwise>
					<xsl:apply-templates mode="sub-manifest-for-delivery" select="."/>
					<xsl:for-each select="lr[is-outbound='true']">
						<xsl:sort select="number"/>
						<xsl:apply-templates mode="lr" select="."/>
						<xsl:if test= "position() mod 10 = 0 or position() = last()">
							<xsl:choose>
								<xsl:when test= "$outbound_count mod 10 &lt; 5">
				                  <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 10)"/>of <xsl:value-of select="ceiling($outbound_count div 10)"/></p>
				                </xsl:when>
								<xsl:otherwise>
									<p style="text-align: right">Page <xsl:value-of select="round(position() div 10)"/> of <xsl:value-of select="round($outbound_count div 10)"/></p>
								</xsl:otherwise>
							</xsl:choose>
							<xsl:if test= "position() = last() and ../../dispatch-event-description != ''">
								<p>	Notes : <xsl:value-of select="../../dispatch-event-description"/></p>
							</xsl:if>
							<p style="page-break-before: always"/>
							<xsl:if test= "position() != last()">
								<xsl:apply-templates mode="sub-manifest-for-delivery" select="../."/>
							</xsl:if>
						</xsl:if>
					</xsl:for-each>
				</xsl:otherwise>
			</xsl:choose>
		<p style="page-break-before: always"/>
		</xsl:for-each>
	</xsl:if>
	<p style="page-break-before: always"/>
	<xsl:if test='$inbound_count != 0'>
		<xsl:for-each select="sub-manifests/sub-manifest">
			<xsl:choose>
				<xsl:when test= "$inbound_count &lt;= 10">
					<xsl:apply-templates mode="sub-manifest-for-pickup" select="."/>
					<xsl:for-each select="lr[is-outbound='false']">
						<xsl:apply-templates mode="pickup_lr" select="."/>
					</xsl:for-each>
					<p style="text-align: right">Page 1 of 1</p>
				</xsl:when>
				<xsl:otherwise>
					<xsl:apply-templates mode="sub-manifest-for-pickup" select="."/>
					<xsl:for-each select="lr[is-outbound='false']">
						<xsl:sort select="number"/>
						<xsl:apply-templates mode="pickup_lr" select="."/>
						<xsl:if test= "position() mod 10 = 0 or position() = last()">
							<xsl:choose>
								<xsl:when test= "$inbound_count mod 10 &lt; 5">
				                  <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 10)"/>of <xsl:value-of select="ceiling($inbound_count div 10)"/></p>
				                </xsl:when>
								<xsl:otherwise>
									<p style="text-align: right">Page <xsl:value-of select="round(position() div 10)"/> of <xsl:value-of select="round($inbound_count div 10)"/></p>
								</xsl:otherwise>
							</xsl:choose>
							<xsl:if test= "position() = last() and ../../dispatch-event-description != ''">
								<p>	Notes : <xsl:value-of select="../../dispatch-event-description"/></p>
							</xsl:if>
							<p style="page-break-before: always"/>
							<xsl:if test= "position() != last()">
								<xsl:apply-templates mode="sub-manifest-for-pickup" select="../."/>
							</xsl:if>
						</xsl:if>
					</xsl:for-each>
				</xsl:otherwise>
			</xsl:choose>
		<p style="page-break-before: always"/>
		</xsl:for-each>
	</xsl:if>
</xsl:template>


<xsl:template match="*" mode="sub-manifest-for-delivery" >
<table>
	<tr>
		<td colspan="3"><b>DELIVERY MANIFEST</b></td>
		<td style="text-align: right;">
			<xsl:if test="true">
				REPRINT
			</xsl:if>
		</td>
		<td style="text-align: right;"><b>Date : </b><xsl:value-of select='../../date'/></td>
	</tr>
	<tr>
		<td style="width:10%;"><b>Manifest :</b></td>
		<td colspan="3">
			<xsl:value-of select='display-number'/>:<xsl:value-of select='../../lane'/>
		</td>
		<td rowspan="3" style="vertical-align: middle; border-left: 1px solid #CCC;">
			<strong><center>
          		<img><xsl:attribute name="src"><xsl:value-of select='../../barcode-url'/></xsl:attribute></img><br/>
          		<xsl:value-of select='../../number'/>
        	</center></strong>
    	</td>
	</tr>
	<tr>
		<td><b>Status :</b></td>
		<td><xsl:value-of select='../../dispatch-event-status'/></td>
		<td><b>Manifest Date :</b></td>
		<td style="width:17%;"><xsl:value-of select='../../manifest-date'/></td>
	</tr>
	<tr>
		<td><b>Origin :</b></td>
		<td><xsl:value-of select='origin-code'/>, <xsl:value-of select='origin'/></td>
		<td><b>Vehicle# :</b></td>
		<td><xsl:value-of select='../../pickup-vehicle-number'/></td>
	</tr>
</table>
<table>
	<tr>
		<td><b>Total# of Consignments :</b></td>
		<td style="text-align: center;"><xsl:value-of select="count(lr[is-outbound='true'])"/></td>
		<td><b>Total Packages: </b></td>
		<td style="text-align: center;"><xsl:value-of select="sum(lr[is-outbound='true']/number-of-packages)"/></td>
		<td><b>Total weight: </b></td>
		<td style="text-align: center;"><xsl:value-of select="sum(lr[is-outbound='true']/weight)"/> Kgs</td>
		<td><b>BA :</b></td>
		<td style="text-align: center;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
	</tr>
</table>
<table class="invisible_table">
	<tr style="font-weight:bold;">
		<td style="width:13%; vertical-align: middle;">LR#</td>
		<td style="width:15%; vertical-align: middle;">Consignor</td>
		<td style="width:25%; vertical-align: middle;">Consignee</td>
		<td style="width:15%; vertical-align: middle;">Consignee Contact</td>
		<td style="vertical-align: middle;">Weight (kgs)</td>
		<td style="vertical-align: middle;"># Packages</td>
		<td style="width:10%; vertical-align: middle;">Delivery date / Time</td>
		<td style="width:15%; vertical-align: middle;">Signature</td>
	</tr>
</table>
<style>

table {
	width: 100%; 
	margin: 0 0; 
	border-collapse: collapse; 
    border:1px solid #CCC;
    font-size: 8.5pt;
}
tr {
    border:none;
}
table.visible_table{
    table-layout: fixed;
    word-wrap:break-word;
}

</style>

</xsl:template>

<xsl:template match="*" mode="sub-manifest-for-pickup" >
<table>
        <tr>
                <td colspan="3"><b>PICKUP MANIFEST</b></td>
                <td style="text-align: right;">
                        <xsl:if test="true">
                                REPRINT
                        </xsl:if>
                </td>
                <td style="text-align: right;"><b>Date : </b><xsl:value-of select='../../date'/></td>
        </tr>
        <tr>
                <td style="width:10%;"><b>Manifest :</b></td>
                <td colspan="3">
                        <xsl:value-of select='display-number'/>:<xsl:value-of select='../../lane'/>
                </td>
                <td rowspan="3" style="vertical-align: middle; border-left: 1px solid #CCC;">
                        <strong><center>
                        <img><xsl:attribute name="src"><xsl:value-of select='../../barcode-url'/></xsl:attribute></img><br/>
                        <xsl:value-of select='../../number'/>
                </center></strong>
        </td>
        </tr>
        <tr>
                <td><b>Status :</b></td>
                <td><xsl:value-of select='../../dispatch-event-status'/></td>
                <td><b>Manifest Date :</b></td>
                <td style="width:17%;"><xsl:value-of select='../../manifest-date'/></td>
        </tr>
        <tr>
                <td><b>Destination :</b></td>
                <td><xsl:value-of select='destination-code'/>, <xsl:value-of select='destination'/></td>
                <td><b>Vehicle# :</b></td>
                <td><xsl:value-of select='../../pickup-vehicle-number'/></td>
        </tr>
</table>
<table>
	<tr>
		<td><b>Total# of Consignments :</b></td>
		<td style="text-align: center;"><xsl:value-of select="count(lr[is-outbound='false'])"/></td>
		<td><b>Total Packages: </b></td>
		<td style="text-align: center;"><xsl:value-of select="sum(lr[is-outbound='false']/number-of-packages)"/></td>
		<td><b>Total weight: </b></td>
		<td style="text-align: center;"><xsl:value-of select="sum(lr[is-outbound='false']/weight)"/>   Kgs</td>
		<td><b>BA :</b></td>
		<td style="text-align: center;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
	</tr>
</table>
<table>
    <tr style="font-weight:bold;">
	    <td style="width:13%; vertical-align: middle;">LR#</td>
	    <td style="width:25%; vertical-align: middle;">Consignor</td>
	    <td style="width:15%; vertical-align: middle;">Consignor Contact</td>
	    <td style="width:15%; vertical-align: middle;">Consignee</td>
	    <td style="vertical-align: middle;">Weight (kgs)</td>
	    <td style="vertical-align: middle;"># Packages</td>
	    <td style="width:10%; vertical-align: middle;">Pickup date / Time</td>
	    <td style="width:15%; vertical-align: middle;">Signature</td>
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

<xsl:template match="*" mode="pickup_lr">
<table  class="visible_table">
	<tr>
		<td style="width:70px"><xsl:value-of select='number'/></td>
		<td style="width:130px"><xsl:value-of select='consignor-company-name'/>,
                        <xsl:value-of select='consignor-address-line1'/><xsl:value-of select='consignor-address-line2'/><xsl:value-of select='consignor-address-line3'/>,
                        <xsl:value-of select='consignor-city'/> - <xsl:value-of select='consignor-pin'/>
                </td>
		<td style="text-align: right; width: 90px;"><xsl:value-of select='consignor-name'/> / <xsl:value-of select='consignor-phone'/></td>
		<td style="width:70px;"><xsl:value-of select='consignee-company-name'/></td>
	        <td style="text-align: right; width:40px;"><xsl:value-of select='weight'/></td>
                <td style="text-align: right; width:20px;"><xsl:value-of select='number-of-packages'/></td>
		<td style="width:60px"></td>
		<td></td>
	</tr>
</table>

</xsl:template>

<xsl:template match="*" mode="lr">
 <table class="visible_table">
	<tr>
		<td style="width:70px"><xsl:value-of select='number'/></td>
		<td style="width:70px"><xsl:value-of select='consignor-company-name'/></td>
		<td style="width:130px">
			<xsl:value-of select='consignee-company-name'/>,
			<xsl:value-of select='consignee-address-line1'/><xsl:value-of select='consignee-address-line2'/><xsl:value-of select='consignee-address-line3'/>,
			<xsl:value-of select='consignee-city'/> - <xsl:value-of select='consignee-pin'/>
		</td>
		<td style="text-align: right; width:90px;"><xsl:value-of select='consignee-name'/> / <xsl:value-of select='consignee-phone'/></td>
		<td style="text-align: right; width:40px;"><xsl:value-of select='weight'/></td>
		<td style="text-align: right; width:20px;"><xsl:value-of select='number-of-packages'/></td>
		<td style="width:60px"></td>
		<td></td>
	</tr>
</table>
</xsl:template>
</xsl:stylesheet>


