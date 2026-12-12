(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 3)
         (= (citythreat city2) 4)
         (= (citythreat city3) 7)
         (= (citythreat city4) 9)
         (= (citythreat city5) 4)
         (= (citythreat city6) 8)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 342)
         (route city0 city1)
         (= (timeTerre city1 city0) 342)
         (route city1 city0)
         (= (timeTerre city7 city1) 383)
         (route city7 city1)
         (= (timeTerre city1 city7) 383)
         (route city1 city7)
         (= (timeTerre city1 city2) 481)
         (route city1 city2)
         (= (timeTerre city1 city3) 32)
         (route city1 city3)
         (= (timeTerre city1 city4) 358)
         (route city1 city4)
         (= (timeTerre city1 city5) 232)
         (route city1 city5)
         (= (timeTerre city1 city6) 231)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 184)
         (route city0 city2)
         (= (timeTerre city2 city0) 184)
         (route city2 city0)
         (= (timeTerre city7 city2) 252)
         (route city7 city2)
         (= (timeTerre city2 city7) 252)
         (route city2 city7)
         (= (timeTerre city2 city1) 481)
         (route city2 city1)
         (= (timeTerre city2 city3) 449)
         (route city2 city3)
         (= (timeTerre city2 city4) 123)
         (route city2 city4)
         (= (timeTerre city2 city5) 249)
         (route city2 city5)
         (= (timeTerre city2 city6) 250)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 311)
         (route city0 city3)
         (= (timeTerre city3 city0) 311)
         (route city3 city0)
         (= (timeTerre city7 city3) 356)
         (route city7 city3)
         (= (timeTerre city3 city7) 356)
         (route city3 city7)
         (= (timeTerre city3 city1) 32)
         (route city3 city1)
         (= (timeTerre city3 city2) 449)
         (route city3 city2)
         (= (timeTerre city3 city4) 326)
         (route city3 city4)
         (= (timeTerre city3 city5) 200)
         (route city3 city5)
         (= (timeTerre city3 city6) 199)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 105)
         (route city0 city4)
         (= (timeTerre city4 city0) 105)
         (route city4 city0)
         (= (timeTerre city7 city4) 202)
         (route city7 city4)
         (= (timeTerre city4 city7) 202)
         (route city4 city7)
         (= (timeTerre city4 city1) 358)
         (route city4 city1)
         (= (timeTerre city4 city2) 123)
         (route city4 city2)
         (= (timeTerre city4 city3) 326)
         (route city4 city3)
         (= (timeTerre city4 city5) 126)
         (route city4 city5)
         (= (timeTerre city4 city6) 127)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 138)
         (route city0 city5)
         (= (timeTerre city5 city0) 138)
         (route city5 city0)
         (= (timeTerre city7 city5) 221)
         (route city7 city5)
         (= (timeTerre city5 city7) 221)
         (route city5 city7)
         (= (timeTerre city5 city1) 232)
         (route city5 city1)
         (= (timeTerre city5 city2) 249)
         (route city5 city2)
         (= (timeTerre city5 city3) 200)
         (route city5 city3)
         (= (timeTerre city5 city4) 126)
         (route city5 city4)
         (= (timeTerre city5 city6) 1)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 139)
         (route city0 city6)
         (= (timeTerre city6 city0) 139)
         (route city6 city0)
         (= (timeTerre city7 city6) 222)
         (route city7 city6)
         (= (timeTerre city6 city7) 222)
         (route city6 city7)
         (= (timeTerre city6 city1) 231)
         (route city6 city1)
         (= (timeTerre city6 city2) 250)
         (route city6 city2)
         (= (timeTerre city6 city3) 199)
         (route city6 city3)
         (= (timeTerre city6 city4) 127)
         (route city6 city4)
         (= (timeTerre city6 city5) 1)
         (route city6 city5)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city7)
         (at person2 city7)
         (at person3 city7)
         (at person4 city7)
         (at plane1 city7)
         (at plane2 city7)
         (at plane3 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 342 184 311 105 138 139 
; Durations (C_G side) : 
; 383 252 356 202 221 222 
; Costs : 
; 3 4 7 9 4 8 
; Central flights : 
; 0 481 32 358 232 231 
; 481 0 449 123 249 250 
; 32 449 0 326 200 199 
; 358 123 326 0 126 127 
; 232 249 200 126 0 1 
; 231 250 199 127 1 0 