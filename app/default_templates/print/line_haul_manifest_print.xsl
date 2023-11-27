<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="manifest">
	<xsl:for-each select="sub-manifests/sub-manifest">
		<xsl:choose>
		  <xsl:when test="is-delivery-sub-manifest='true'">

        <xsl:choose>
					<xsl:when test= "lrs-count &lt;= 10">
						<xsl:apply-templates mode="sub-manifest" select="."/>
						<xsl:apply-templates mode="lr" select="lr"/>
						<p style="text-align: right">Page 1 of 1</p>
					</xsl:when>
					<xsl:otherwise>
						<xsl:apply-templates mode="sub-manifest" select="."/>
						<xsl:for-each select="lr">
							<xsl:sort select="number"/>
							<xsl:apply-templates mode="lr" select="."/>
							<xsl:if test= "position() mod 10 = 0 or position() = last()">
								<xsl:choose>
									<xsl:when test= "../lrs-count mod 10 &lt; 5">
					            <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 10)"/>of <xsl:value-of select="ceiling(../lrs-count div 10)"/></p>
					        </xsl:when>
									<xsl:otherwise>
										<p style="text-align: right">Page <xsl:value-of select="round(position() div 10)"/> of <xsl:value-of select="round(../lrs-count div 10)"/></p>
									</xsl:otherwise>
								</xsl:choose>
								<xsl:if test= "position() = last() and ../../dispatch-event-description != ''">
									<p>	Notes : <xsl:value-of select="../../dispatch-event-description"/></p>
								</xsl:if>
								<p style="page-break-before: always"/>
								<xsl:if test= "position() != last()">
									<xsl:apply-templates mode="sub-manifest" select="../."/>
								</xsl:if>
							</xsl:if>
						</xsl:for-each>
					</xsl:otherwise>
				</xsl:choose>
	      <p style="page-break-before: always"/>

			</xsl:when>
			<xsl:otherwise>
				<xsl:choose>
				<xsl:when test= "lrs-count &lt;= 25 and lrs-count &gt;= 1">
					<xsl:apply-templates mode="sub-manifest" select="."/>
					<xsl:apply-templates mode="lr" select="lr"/>
					<p style="text-align: right">Page 1 of 1</p>
				</xsl:when>
				<xsl:otherwise>
					<xsl:if test= "lrs-count &gt;= 1">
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
		                  <p style="text-align: right">Page <xsl:value-of select="round(position() div 25)"/> of <xsl:value-of select="round(../lrs-count div 25)"/> of <xsl:value-of select="round(../lrs-count div 25)"/></p>
		                </xsl:otherwise>
		            </xsl:choose>
								<p style="page-break-before: always"/>
								<xsl:if test= "position() != last()">
									<xsl:apply-templates mode="sub-manifest" select="../."/>
								</xsl:if>
							</xsl:if>
						</xsl:for-each>
					</xsl:if>
				</xsl:otherwise>
			</xsl:choose>
		 <p style="page-break-before: always"/>
	   </xsl:otherwise>
		</xsl:choose>	
	</xsl:for-each>
</xsl:template>


<xsl:template match="*" mode="sub-manifest">
    <xsl:choose>
    	<xsl:when test="is-delivery-sub-manifest='true'">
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
						<td style="text-align: center;"><xsl:value-of select='lrs-count'/></td>
						<td><b>Total Packages: </b></td>
						<td style="text-align: center;"><xsl:value-of select='lrs-total-items'/></td>
						<td><b>Total weight: </b></td>
						<td style="text-align: center;"><xsl:value-of select='lrs-total-weight'/>   Tonnes</td>
						<td><b>BA :</b></td>
						<td style="text-align: center;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
					</tr>
				</table>
				<table class="invisible_table">
					<xsl:choose>
						<xsl:when test= "../../cod-amount != '0.0' and ../../cod-amount != '' and ../../balance-to-pay-amount != '0.0' and ../../balance-to-pay-amount != ''">
							<tr style="font-weight:bold;">
								<td style="width:70px; vertical-align: middle;">LR#</td>
								<td style="width:60px; vertical-align: middle;">Consignor</td>
								<td style="width:110px; vertical-align: middle;">Consignee</td>
								<td style="width:75px; vertical-align: middle;">Consignee Contact</td>
								<td style="width:35px; vertical-align: middle;">Weight (kgs)</td>
								<td style="width:20px; vertical-align: middle;"># Pkgs</td>
								<xsl:if test= "../../cod-amount != '0.0' and ../../cod-amount != ''">
									<td style="vertical-align: middle; width:42px;">COD Amount</td>
								</xsl:if>
								<xsl:if test= "../../balance-to-pay-amount != '0.0' and ../../balance-to-pay-amount != ''">
									<td style="vertical-align: middle; width:42px;">To Pay Amount</td>
								</xsl:if>
								<td style="width:0px; vertical-align: middle;">Delivery date / Time</td>
								<td style="vertical-align: middle;text-align: right;">Signature</td>
							</tr>
						</xsl:when>
						<xsl:otherwise>
							<tr style="font-weight:bold;">
								<td style="width:70px; vertical-align: middle;">LR#</td>
								<td style="width:75px; vertical-align: middle;">Consignor</td>
								<td style="width:125px; vertical-align: middle;">Consignee</td>
								<td style="width:95px; vertical-align: middle;">Consignee Contact</td>
								<td style="width:35px; vertical-align: middle;">Weight (kgs)</td>
								<td style="width:25px; vertical-align: middle;"># Pkgs</td>
								<xsl:if test= "../../cod-amount != '0.0' and ../../cod-amount != ''">
									<td style="vertical-align: middle;">COD Amount</td>
								</xsl:if>
								<xsl:if test= "../../balance-to-pay-amount != '0.0' and ../../balance-to-pay-amount != ''">
									<td style="vertical-align: middle;">To Pay Amount</td>
								</xsl:if>
								<td style="width:65px; vertical-align: middle;">Delivery date / Time</td>
								<td style="vertical-align: middle;text-align: right;">Signature</td>
							</tr>
						</xsl:otherwise>
					</xsl:choose>
				</table>
				<style>

				table {
					width: 100%; 
					margin: 0 0; 
					border-collapse: collapse; 
				    border:1px solid #CCC;
				    font-size: 7pt;
				}
				tr {
				    border:none;
				}
				table.visible_table{
				    table-layout: fixed;
				    word-wrap:break-word;
				}

				</style>
    	</xsl:when>
    	<xsl:otherwise>
    		<table>
					<tr>
						<td colspan="3"><b>LINE HAUL LANE MANIFEST</b></td>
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
    	</xsl:otherwise>
    </xsl:choose>

</xsl:template>

<xsl:template match="*" mode="lr">
	<xsl:choose>
   	<xsl:when test="is-in-direct-delivery-sub-manifest='true'">
    	<table class="visible_table">
				  <xsl:choose>
						<xsl:when test= "../../../cod-amount != '0.0' and ../../../cod-amount != '' and ../../../balance-to-pay-amount != '0.0' and ../../../balance-to-pay-amount != ''">
							<tr>
								<td style="width:70px"><xsl:value-of select='number'/></td>
								<td style="width:60px"><xsl:value-of select='consignor-company-name'/></td>
								<td style="width:110px">
									<xsl:value-of select='consignee-company-name'/>,
									<xsl:value-of select='consignee-address-line1'/>,
									<xsl:if test='consignee-address-line1 != consignee-address-line2'>
										<xsl:value-of select='consignee-address-line2'/>,
									</xsl:if>
									<xsl:if test='consignee-address-line1 != consignee-address-line3 and consignee-address-line2 != consignee-address-line3'>
										<xsl:value-of select='consignee-address-line3'/>,
									</xsl:if>
									<xsl:value-of select='consignee-city'/> - <xsl:value-of select='consignee-pin'/>
								</td>
								<td style="text-align: right; width:75px;"><xsl:value-of select='consignee-name'/> / <xsl:value-of select='consignee-phone'/></td>
								<td style="text-align: right; width:35px;"><xsl:value-of select='weight'/></td>
								<td style="text-align: right; width:20px;"><xsl:value-of select='number-of-packages'/></td>
								<xsl:if test= "../../../cod-amount != '0.0' and ../../../cod-amount != ''">
									<td style="text-align: right; width:50px;"><xsl:value-of select='cod-amount'/></td>
								</xsl:if>
								<xsl:if test= "../../../balance-to-pay-amount != '0.0' and ../../../balance-to-pay-amount != ''">
									<td style="text-align: right; width:50px;"><xsl:value-of select='balance-to-pay-amount'/></td>
								</xsl:if>
								<td style="width:40px"></td>
								<td></td>
							</tr>
						</xsl:when>
						<xsl:otherwise>
							<tr>
								<td style="width:70px"><xsl:value-of select='number'/></td>
								<td style="width:70px"><xsl:value-of select='consignor-company-name'/></td>
								<td style="width:130px">
									<xsl:value-of select='consignee-company-name'/>,
									<xsl:value-of select='consignee-address-line1'/>,
									<xsl:if test='consignee-address-line1 != consignee-address-line2'>
										<xsl:value-of select='consignee-address-line2'/>,
									</xsl:if>
									<xsl:if test='consignee-address-line1 != consignee-address-line3 and consignee-address-line2 != consignee-address-line3'>
										<xsl:value-of select='consignee-address-line3'/>,
									</xsl:if>
									<xsl:value-of select='consignee-city'/> - <xsl:value-of select='consignee-pin'/>
								</td>
								<td style="text-align: right; width:90px;"><xsl:value-of select='consignee-name'/> / <xsl:value-of select='consignee-phone'/></td>
								<td style="text-align: right; width:40px;"><xsl:value-of select='weight'/></td>
								<td style="text-align: right; width:20px;"><xsl:value-of select='number-of-packages'/></td>
								<xsl:if test= "../../../cod-amount != '0.0' and ../../../cod-amount != ''">
									<td style="text-align: right;"><xsl:value-of select='cod-amount'/></td>
								</xsl:if>
								<xsl:if test= "../../../balance-to-pay-amount != '0.0' and ../../../balance-to-pay-amount != ''">
									<td style="text-align: right;"><xsl:value-of select='balance-to-pay-amount'/></td>
								</xsl:if>
								<td style="width:60px"></td>
								<td></td>
							</tr>
						</xsl:otherwise>
					</xsl:choose>
				</table>	
   	</xsl:when>
   	<xsl:otherwise>
       <table>
				<tr>
					<td style="width:25%;"><xsl:value-of select='number'/></td>
					<td style="width:20%;"><xsl:value-of select='consignor-city'/></td>
					<td style="width:20%;"><xsl:value-of select='consignee-city'/></td>
					<td style="width:20%;"><xsl:value-of select='weight'/></td>
					<td style="width:20%;"><xsl:value-of select='number-of-packages'/></td>
				</tr>
			</table>
   	</xsl:otherwise>
  </xsl:choose>	
</xsl:template>

<xsl:template match="*" mode="total">
<table>
	<tr style="font-weight: bold;">
		<td colspan="2" style="width:50%;"></td>
		<td style="width:15%;">TOTAL</td>
		<td style="width:20%;"><xsl:value-of select='../lrs-total-weight'/>(Tonnes)</td>
		<td><xsl:value-of select='../lrs-total-items'/></td>
</table>
</xsl:template>

</xsl:stylesheet>
