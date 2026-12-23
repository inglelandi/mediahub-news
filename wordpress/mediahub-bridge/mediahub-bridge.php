<?php
/**
 * Plugin Name: Mediahub Bridge
 * Description: Adds a compact "mediahub" field to posts in the REST API so the Mediahub News app can draw a feed card from one request, and lets the app ask for the most viewed posts.
 * Version: 0.2.0
 * Requires at least: 6.2
 * Requires PHP: 7.4
 * License: GPL-2.0-or-later
 * Text Domain: mediahub-bridge
 */

defined( 'ABSPATH' ) || exit;

/**
 * Register the read-only "mediahub" field on posts.
 */
function mediahub_bridge_register_field() {
	register_rest_field(
		'post',
		'mediahub',
		array(
			'get_callback' => 'mediahub_bridge_get_field',
			'schema'       => array(
				'description' => __( 'Card data for the Mediahub News app.', 'mediahub-bridge' ),
				'type'        => 'object',
				'context'     => array( 'view', 'embed' ),
				'readonly'    => true,
			),
		)
	);
}
add_action( 'rest_api_init', 'mediahub_bridge_register_field' );

/**
 * Declare the "mediahub_sort" parameter of the posts collection.
 *
 * @param array $params Collection parameters.
 * @return array
 */
function mediahub_bridge_collection_params( $params ) {
	$params['mediahub_sort'] = array(
		'description' => __( 'Set to "views", together with "after", for the most viewed posts first.', 'mediahub-bridge' ),
		'type'        => 'string',
		'enum'        => array( 'views' ),
	);
	return $params;
}
add_filter( 'rest_post_collection_params', 'mediahub_bridge_collection_params' );

/**
 * Sort by the view count WP-PostViews keeps in the "views" post meta.
 *
 * Only with "after", so a public request cannot sort the whole archive.
 *
 * @param array           $args    WP_Query arguments.
 * @param WP_REST_Request $request The request.
 * @return array
 */
function mediahub_bridge_sort_by_views( $args, $request ) {
	if ( 'views' !== $request['mediahub_sort'] || empty( $request['after'] ) ) {
		return $args;
	}
	$args['meta_key'] = 'views'; // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_key -- "after" bounds the rows.
	$args['orderby']  = array(
		'meta_value_num' => 'DESC',
		'date'           => 'DESC',
	);
	return $args;
}
add_filter( 'rest_post_query', 'mediahub_bridge_sort_by_views', 10, 2 );

/**
 * Build the card data for one post.
 *
 * The app must keep "id" in its _fields list; the controller only passes the fields it was asked for.
 *
 * @param array $post Prepared post data from the REST controller.
 * @return array
 */
function mediahub_bridge_get_field( $post ) {
	$post_id = isset( $post['id'] ) ? (int) $post['id'] : 0;
	$image   = null;
	$src     = wp_get_attachment_image_src( (int) get_post_thumbnail_id( $post_id ), 'medium_large' );
	if ( $src ) {
		$image = array(
			'url'    => $src[0],
			'width'  => (int) $src[1],
			'height' => (int) $src[2],
		);
	}
	return array(
		'image'       => $image,
		'author_name' => get_the_author_meta( 'display_name', (int) get_post_field( 'post_author', $post_id ) ),
		'categories'  => mediahub_bridge_terms( $post_id, 'category' ),
		'tags'        => mediahub_bridge_terms( $post_id, 'post_tag' ),
	);
}

/**
 * Terms of one taxonomy as id/name/slug triples.
 *
 * @param int    $post_id  Post ID.
 * @param string $taxonomy Taxonomy name.
 * @return array
 */
function mediahub_bridge_terms( $post_id, $taxonomy ) {
	$terms = get_the_terms( $post_id, $taxonomy );
	if ( ! is_array( $terms ) ) {
		return array();
	}
	$out = array();
	foreach ( $terms as $term ) {
		$out[] = array(
			'id'   => (int) $term->term_id,
			'name' => $term->name,
			'slug' => $term->slug,
		);
	}
	return $out;
}
