<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

<xsl:value-of select="requester-name"/> has accepted your response to this RFP. Please refer the summary of shipment information below.

Shipment Details:
 Reference            : <xsl:value-of select="reference"/>
 Shipment             : <xsl:value-of select="summary"/>
 Due date             : <xsl:value-of select="due-at"/>

</xsl:template>
</xsl:stylesheet>
