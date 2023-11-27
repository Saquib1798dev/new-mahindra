<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable"> 
Hello,

Trip # <xsl:value-of select="number"/> has been dispatched from <xsl:value-of select="dispatch-facility-name"/> on <xsl:value-of select="dispatch-date"/>

Details of dispatch are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Origin                : <xsl:value-of select="origin-facility-name"/>
Destination           : <xsl:value-of select="final-destination-facility-name"/>
Vehicle #      				: <xsl:value-of select="vehicle-number"/>

For more details on the trip, please check consignment trip.
--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
