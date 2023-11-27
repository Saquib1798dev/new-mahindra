<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Request# <xsl:value-of select="reference-number"/> has been created consignments to you by <xsl:value-of select="requester-name"/>.

Pick up details are as below.

Origin                : <xsl:value-of select="origin-full-name"/>
Destination           : <xsl:value-of select="destination-full-name"/>
Ready for pickup date : <xsl:value-of select="ready-for-pickup-at"/>
Total weight          : <xsl:value-of select="chargable-weight"/>&#160;<xsl:value-of select="weight-measure"/>
Total pieces          : <xsl:value-of select="number-of-packages"/>
<xsl:choose>
<xsl:when test="is-ftl = 'true'">
Type of Vehicle       : <xsl:value-of select="truck-details"/>

Please arrange for vehicle.
</xsl:when>
<xsl:otherwise>

Please arrange for pickup.
</xsl:otherwise>
</xsl:choose>
For more details on the request, please check the request online.
--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
