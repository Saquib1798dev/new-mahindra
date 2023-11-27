<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

<xsl:value-of select="requester-name"/>  has selected you as one of the service provider to quote for this request.

Please refer to the summary of shipment information below. You can click on the link provided
below to respond to this quote. It is important that you respond to this quote request at the
earliest to ensure your response is available to shipper for booking consideration.

Shipment Details:
 Reference            : <xsl:value-of select="reference-number"/> 
 Shipment             : <xsl:value-of select="origin-city"/>  to <xsl:value-of select="destination-city"/> 
 Consignment Weight   : <xsl:value-of select="chargable-weight"/>&#160;<xsl:value-of select="weight-measure"/> 
 Consignment Detail   : <xsl:value-of select="consignment-conetnts-size"/>  item(s)
<xsl:if test="is-ftl = 'true'"> 
 Type of Vehicle       : <xsl:value-of select="truck-details"/>
</xsl:if>

Please note that you can provide more than one quote for this request.
</xsl:template>
</xsl:stylesheet>
