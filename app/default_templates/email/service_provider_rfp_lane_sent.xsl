<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

<xsl:value-of select="requester-name"/>  has selected you as one of the service provider to quote for this RFP .

Please refer to the summary of shipment information below. You can click on the link provided
below to respond to this quote. It is important that you respond to this quote request at the
earliest to ensure your response is available to shipper for booking consideration.

Shipment Details:
 Reference            : <xsl:value-of select="reference"/>
 Shipment             : <xsl:value-of select="summary"/>
 Due date             : <xsl:value-of select="due-at"/>

Please note that you can provide more than one quote for this request.

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
