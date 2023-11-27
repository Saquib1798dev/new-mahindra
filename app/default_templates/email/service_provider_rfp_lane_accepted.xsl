<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

<xsl:value-of select="requester-name"/> has accepted your response for this RFP. Please refer the summary below.

Shipment Details:
 Reference            : <xsl:value-of select="reference"/>
 Shipment             : <xsl:value-of select="summary"/>
 Due date             : <xsl:value-of select="due-at"/>

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
