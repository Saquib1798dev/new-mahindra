<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="trip">
  <table>
  	<tr>
  	   <td colspan="2">
          <center><img src = "{logo}" width="150px" height="70px"></img></center>
  	   </td>
  	   <td colspan="2">
  	   		<center>
  	   			<b>TRIP HIRE CONTRACT</b><br/>
  	   			Trip Sheet # <b><xsl:value-of select="number"/></b><br/>
            <xsl:if test="status = 'closed'"><b>DUPLICATE</b></xsl:if>
  	   		</center>
  	   </td>
  	   <td colspan="2"> 
  	   	<strong>
          <center><img style="width:150px; height:50px;"><xsl:attribute name="src"><xsl:value-of select='barcode-url'/></xsl:attribute></img><br/><xsl:value-of select="number"/></center>
        </strong>
       </td>
  	</tr>
  	<tr>
  		<td colspan="6">
  	   		 <b> Reg Office :</b>&#160;&#160;<xsl:value-of select='service-provider-name'/>,&#160;&#160;<xsl:value-of select="service-provider-address-text"/>
        </td>
  	</tr>
  	<tr>
  		<td><b>Route :</b></td>
  		<td colspan="3"><xsl:value-of select='lane'/></td>
  		<td><b>BA :</b></td>
  		<td><xsl:value-of select='secondary-service-provider-name'/></td>
  	</tr>
  	<tr>
  		<td><b>Location/Branch :</b></td>
  		<td><xsl:value-of select='dispatch-from-last-facility-name'/></td>
  		<td colspan="2"></td>
  		<td><b>VHC # :</b></td>
  		<td><xsl:value-of select='VHC'/></td>
  	</tr>
  	<tr>
  		<td><b>Driver Name :</b></td>
  		<td><xsl:value-of select='driver-name'/></td>
  		<td><b>Driver Number :</b></td>
  		<td><xsl:value-of select='driver-mobile-number'/></td>
  		<td><b>Vehicle# :</b></td>
  		<td><xsl:value-of select='pickup-vehicle-number'/></td>
  	</tr>
  </table>
  <table class="visible_table">
  	<tr>
  		<td style="width:50%;" colspan="3"><b>Manifest# </b></td>
  		<td style="width:17%;"><b># Consignments</b></td>
  		<td style="width:23%;"><b>Total Weight (Tonnes)</b></td>
  		<td style="width:10%;"><b># Pieces</b></td>
  	</tr>
  	<xsl:for-each select="sub-manifests/sub-manifest">
  		<tr>
  			<td colspan="3">
  				<xsl:value-of select='display-number'/>&#160;&#160;(<xsl:value-of select='origin'/> to <xsl:value-of select='destination'/>)&#160;&#160;<xsl:value-of select='status'/>
  			</td>
  			<td style="text-align: center;"><xsl:value-of select='lrs-count'/></td>
  			<td style="text-align: center;"><xsl:value-of select='lrs-total-weight'/></td>
  			<td style="text-align: center;"><xsl:value-of select='lrs-total-items'/></td>  			
  		</tr>
  	</xsl:for-each>
    <tr>
      <td style="text-align: right;" colspan="3"><b>Total </b></td>
      <td style="text-align: center;"><xsl:value-of select='sum(sub-manifests/sub-manifest/lrs-count)'/></td>
      <td style="text-align: center;"><xsl:value-of select='sum(sub-manifests/sub-manifest/lrs-total-weight)'/></td>
      <td style="text-align: center;"><xsl:value-of select='sum(sub-manifests/sub-manifest/lrs-total-items)'/></td>
    </tr>
  </table>
  <table>
  	<tr>
  		<td style="width:20%;"><b>Seal#</b></td>
  		<td style="width:25%;"><xsl:value-of select='seal-number'/></td>
  		<td style="width:2%;"></td>
  		<td style="width:20%;"><b>Seal Status</b></td>
  		<td></td>
  	</tr>
  	<tr>
  		<td><b>Departure Date</b></td>
  		<td><xsl:value-of select='depature-date'/></td>
  		<td></td>
  		<td><b>Arrival Date</b></td>
  		<td></td>
  	</tr>
  	<tr>
  		<td><b>Departure Time</b></td>
  		<td><xsl:value-of select='depature-time'/></td>
  		<td></td>
  		<td><b>Arrival Time</b></td>
  		<td></td>
  	</tr>
  </table>
  <div class="clear"></div>
  	<div class= "primary">
  	  <p>
  	    I hereby declare that I have agreed and accepted terms and conditions setforth for the trip hire contract and warrant that the document and information stated hereinabove are true and correct.
  	  </p><br/>
  	  ______________________________________________<br/>
  	  Signature of <xsl:value-of select='service-provider-name'/> Representitive<br/><br/>
  	  ______________________________________________<br/>
  	  Signature of Booking Incharge for <xsl:value-of select='service-provider-name'/>
  	</div>
  	<div class= "secondary">
  	  <p>
  	    I will be held responsible if any discrepancies (I,e count or damages) observed by <xsl:value-of select='service-provider-name'/> after handing over the goods/material and/or during transit and/or prior delivery of the said good/material.
  	  </p><br/>
  	  ______________________________________________<br/>
  	  Signature of Driver/Owner
  </div>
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
</xsl:stylesheet>