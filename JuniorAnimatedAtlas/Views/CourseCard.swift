//
//  CourseCard.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 24/11/26.
//

import SwiftUI

//struct CourseCard: View {
//    let course: DownloadManifestCourse
//
//    private var imageAssetName: String {
//        print("\(course.courseImage)")
//        
//        let url = URL(fileURLWithPath: course.courseImage)
//            .deletingPathExtension()
//            .lastPathComponent
//        
//        print("\(url)")
//        
//        return url
//    }
//
//    var body: some View {
//        VStack(spacing: 0) {
//            Image(imageAssetName)
//                .resizable()
//                .scaledToFill()
//                .frame(maxWidth: .infinity)
//                .aspectRatio(0.84, contentMode: .fit)
//                .clipped()
//
//            Text(course.courseTitle)
//                .font(.system(size: 17, weight: .bold))
//                .foregroundColor(Color(hex: 0x171717))
//                .multilineTextAlignment(.center)
//                .lineLimit(3)
//                .minimumScaleFactor(0.85)
//                .frame(maxWidth: .infinity, minHeight: 72)
//                .padding(.horizontal, 8)
//                .background(Color.white)
//        }
//        .background(Color.white)
//        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
//        .shadow(color: .black.opacity(0.16), radius: 7, x: 0, y: 4)
//        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
//    }
//}

struct CourseCard: View {

    let course: DownloadManifestCourse
    let cardWidth: CGFloat

    private var imageAssetName: String {
        URL(fileURLWithPath: course.courseImage)
            .deletingPathExtension()
            .lastPathComponent
    }
    
//    private var imageAssetName: String {
//        let baseName = URL(fileURLWithPath: course.courseImage)
//            .deletingPathExtension()
//            .lastPathComponent
//
//        return "\(baseName)_landscape"
//    }

    private var imageHeight: CGFloat {
//        cardWidth / 0.84
        cardWidth
    }

    var body: some View {
        VStack(spacing: 0) {
            
            /*
             Image(imageAssetName)
                 .resizable()
                 .aspectRatio(contentMode: .fill)
                 .frame(
                     width: cardWidth,
                     height: cardWidth
                 )
                 .clipped()
             */

            Image(imageAssetName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(
                    width: cardWidth,
                    height: imageHeight
                )
                .clipped()

            Text(course.courseTitle)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(Color(hex: 0x171717))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .frame(
                    width: cardWidth,
                    height: 76
                )
                .padding(.horizontal, 6)
                .background(Color.white)
        }
        .frame(width: cardWidth)
        .background(Color.white)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 20,
                style: .continuous
            )
        )
        .shadow(
            color: .black.opacity(0.15),
            radius: 7,
            x: 0,
            y: 4
        )
    }
}
